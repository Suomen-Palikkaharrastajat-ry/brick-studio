module Game.MoveModeTest exposing (suite)

{-| Unit tests for `Game.MoveMode`.
-}

import Expect
import Game.MoveMode as MoveMode
import Html.Attributes as Attr
import I18n exposing (Language(..))
import LDraw.Document as Document
import Math.Matrix4 as Mat4
import Set
import Studio.Core as Core
import Studio.Shortcuts as StudioShortcuts
import Studio.Step exposing (StepSize(..))
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector


testStudio : Core.Model
testStudio =
    let
        doc : Document.Document
        doc =
            Document.parse "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 70 20 0 0 1 0 0 0 1 0 0 0 1 base.dat"
    in
    Core.init
        { ldrawBase = ""
        , ldrawFallbackBase = ""
        , defaultModelUrl = ""
        , initialHash = ""
        , supportsPointerEvents = True
        , document = doc
        , gridStep = Nothing
        , rotateStep = Nothing
        , snapDistance = Nothing
        , collisionMode = Nothing
        }
        |> Tuple.first


suite : Test
suite =
    describe "Game.MoveMode"
        [ test "stepDistances match Brick Play's Stud, HalfStud, and Bit steps" <|
            \_ ->
                Expect.all
                    [ \_ -> MoveMode.stepDistances Stud |> Expect.equal { horizontal = 20, vertical = 24 }
                    , \_ -> MoveMode.stepDistances HalfStud |> Expect.equal { horizontal = 10, vertical = 8 }
                    , \_ -> MoveMode.stepDistances Bit |> Expect.equal { horizontal = 1, vertical = 1 }
                    ]
                    ()
        , test "withoutLockedBase moves unlocked bricks while leaving locked base fixed" <|
            \_ ->
                let
                    isBase p =
                        p.part == "base.dat"

                    allIds =
                        Core.getPlacements testStudio |> List.map .id |> Set.fromList

                    selected =
                        Core.update (Core.Select allIds) testStudio |> (\( m, _, _ ) -> m)

                    moved =
                        MoveMode.withoutLockedBase isBase (MoveMode.moveSelected Stud StudioShortcuts.Up) selected
                            |> (\( m, _, _ ) -> m)

                    yOf partName studio =
                        Core.getPlacements studio
                            |> List.filter (\p -> p.part == partName)
                            |> List.head
                            |> Maybe.map (\p -> (Mat4.toRecord p.matrix).m24)
                in
                Expect.all
                    [ \m -> Expect.equal allIds m.selection
                    , \m -> Expect.equal (Just -24) (yOf "3001.dat" m)
                    , \m -> Expect.equal (Just 0) (yOf "base.dat" m)
                    ]
                    moved
        , test "recordTap opens movement mode only on a quick second tap on the same selection" <|
            \_ ->
                let
                    brickId =
                        Core.getPlacements testStudio
                            |> List.filter (\p -> p.part == "3001.dat")
                            |> List.map .id
                            |> Set.fromList

                    selected =
                        Core.update (Core.Select brickId) testStudio |> (\( m, _, _ ) -> m)

                    first =
                        MoveMode.recordTap (\p -> p.part == "base.dat") selected 1000 Nothing

                    second =
                        MoveMode.recordTap (\p -> p.part == "base.dat") selected 1300 first.lastTap

                    slow =
                        MoveMode.recordTap (\p -> p.part == "base.dat") selected 2000 first.lastTap
                in
                Expect.all
                    [ \_ -> Expect.equal Nothing first.opened
                    , \_ -> Expect.equal (Just brickId) second.opened
                    , \_ -> Expect.equal Nothing slow.opened
                    ]
                    ()
        , test "toolbar on narrow 360px phone keeps Undo, Redo, step sizes, and Done visible in a 2-row layout" <|
            \_ ->
                MoveMode.toolbar
                    { language = En
                    , width = 360
                    , movable = True
                    , canUndo = True
                    , canRedo = True
                    , stepSize = HalfStud
                    , toolbarLabel = "Move brick"
                    , undoLabel = "Undo"
                    , redoLabel = "Redo"
                    , moveLeftLabel = "Left"
                    , moveRightLabel = "Right"
                    , moveAwayLabel = "Away"
                    , moveTowardLabel = "Toward"
                    , moveUpLabel = "Up"
                    , moveDownLabel = "Down"
                    , stepGroupLabel = "Step size"
                    , bitLabel = "Bit"
                    , doneLabel = "Done"
                    , onUndo = ()
                    , onRedo = ()
                    , onMove = \_ -> ()
                    , onSetStepSize = \_ -> ()
                    , onClose = ()
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.attribute (Attr.attribute "data-testid" "movement-toolbar") ]
                        , Query.has [ Selector.style "flex-direction" "column" ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Undo") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Redo") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Stud step") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Half-stud step") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Bit step") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Done") ]
                        ]
        ]
