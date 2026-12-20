module Game.BuilderToolbarTest exposing (suite)

{-| Unit tests for `Game.BuilderToolbar`.
-}

import Expect
import Game.BuilderToolbar as BuilderToolbar
import Game.XboxHints exposing (Button(..))
import Html exposing (button, text)
import Html.Attributes as Attr
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector


type Msg
    = Undo
    | Redo
    | TurnLeft
    | TurnRight
    | TipForward
    | Raise
    | Lower
    | Duplicate
    | Copy
    | Paste
    | Delete
    | TidyUp
    | Search


action : String -> Msg -> Bool -> BuilderToolbar.Action Msg
action label msg enabled =
    { enabled = enabled
    , label = label
    , msg = msg
    , xboxHint = Nothing
    , testId = Nothing
    }


suite : Test
suite =
    describe "Game.BuilderToolbar"
        [ test "renders core, optional SNOT tipForward, Duplicate, Copy, Paste, and leading/trailing extras" <|
            \_ ->
                BuilderToolbar.view
                    { toolbarLabel = "Part modeling tools"
                    , testId = "modelling-toolbar"
                    , xboxConnected = False
                    , leading = [ button [ Attr.attribute "data-testid" "tidy-btn" ] [ text "Tidy" ] ]
                    , undo = action "Undo" Undo True
                    , redo = action "Redo" Redo False
                    , turnLeft = action "Turn left" TurnLeft True
                    , turnRight = { enabled = True, label = "Turn right", msg = TurnRight, xboxHint = Just BtnY, testId = Nothing }
                    , tipForward = Just (action "Tip forward" TipForward True)
                    , raise = action "Raise" Raise True
                    , lower = action "Lower" Lower True
                    , duplicate = Just (action "Duplicate" Duplicate True)
                    , copy = Just (action "Copy" Copy True)
                    , paste = Just (action "Paste" Paste True)
                    , delete = action "Delete" Delete True
                    , trailing = [ button [ Attr.attribute "data-testid" "search-btn" ] [ text "Search" ] ]
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.attribute (Attr.attribute "data-testid" "modelling-toolbar") ]
                        , Query.has [ Selector.attribute (Attr.attribute "role" "toolbar") ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-testid" "tidy-btn") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Undo") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Redo") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Tip forward") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Duplicate") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Copy") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Paste") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Delete") ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-testid" "search-btn") ]
                        , Query.has [ Selector.style "overflow-x" "auto" ]
                        , Query.has [ Selector.style "justify-content" "safe center" ]
                        ]
        , test "enabledIf returns Just only when True" <|
            \_ ->
                Expect.all
                    [ \_ -> BuilderToolbar.enabledIf True Undo |> Expect.equal (Just Undo)
                    , \_ -> BuilderToolbar.enabledIf False Undo |> Expect.equal Nothing
                    ]
                    ()
        ]
