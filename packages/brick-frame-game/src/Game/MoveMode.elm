module Game.MoveMode exposing
    ( LastTap
    , StepSize
    , ToolbarConfig
    , builderNudgeSteps
    , canMove
    , doubleTapMs
    , keepOpen
    , moveSelected
    , openSelection
    , recordTap
    , stepDistances
    , toolbar
    , withoutLockedBase
    )

{-| Shared movement mode for the Brick Frame game builders (`Pages.Build`):
double-tapping or selecting a non-base brick opens a touch-friendly 6-direction
nudge toolbar with `Stud`, `HalfStud`, and `Bit` step sizes (`Studio.Step`),
while keeping any locked starter base in place.
-}

import FeatherIcons
import Game.BuilderLayout as BuilderLayout
import Game.BuilderToolbar as BuilderToolbar
import Html exposing (Html, button, div, text)
import Html.Attributes as Attr
import Html.Events exposing (onClick)
import I18n exposing (Language)
import LDraw.Document as Document
import Set exposing (Set)
import Studio.Core as Core
import Studio.Shortcuts as StudioShortcuts
import Studio.Step as Step


{-| Step size of movement-mode nudges, re-aliased from `Studio.Step.StepSize`.
-}
type alias StepSize =
    Step.StepSize


{-| Timestamp and selection of the most recent tap for double-tap detection.
-}
type alias LastTap =
    { at : Int
    , selection : Set Int
    }


{-| Configuration for rendering the movement toolbar.
-}
type alias ToolbarConfig msg =
    { language : Language
    , width : Int
    , movable : Bool
    , canUndo : Bool
    , canRedo : Bool
    , stepSize : StepSize
    , toolbarLabel : String
    , undoLabel : String
    , redoLabel : String
    , moveLeftLabel : String
    , moveRightLabel : String
    , moveAwayLabel : String
    , moveTowardLabel : String
    , moveUpLabel : String
    , moveDownLabel : String
    , stepGroupLabel : String
    , bitLabel : String
    , doneLabel : String
    , onUndo : msg
    , onRedo : msg
    , onMove : StudioShortcuts.NudgeDirection -> msg
    , onSetStepSize : StepSize -> msg
    , onClose : msg
    }


{-| Maximum milliseconds between two taps on the same selection to count as a
double-tap.
-}
doubleTapMs : Int
doubleTapMs =
    400


{-| Default builder keyboard/drag nudge distances in LDU.
-}
builderNudgeSteps : { horizontal : Float, vertical : Float }
builderNudgeSteps =
    { horizontal = 20, vertical = 8 }


{-| LDU nudge distances for a movement-mode `StepSize`.
-}
stepDistances : StepSize -> { horizontal : Float, vertical : Float }
stepDistances =
    Step.steps


{-| Whether the selection holds at least one movable placement that is not
locked by `isLockedBase`.
-}
canMove : (Document.Placement -> Bool) -> Core.Model -> Bool
canMove isLockedBase studio =
    Core.selectionMovable studio
        && (Core.getPlacements studio
                |> List.any (\p -> Set.member p.id studio.selection && not (isLockedBase p))
           )


{-| Return `Just studio.selection` if `canMove`, else `Nothing`.
-}
openSelection : (Document.Placement -> Bool) -> Core.Model -> Maybe (Set Int)
openSelection isLockedBase studio =
    if canMove isLockedBase studio then
        Just studio.selection

    else
        Nothing


{-| Record a tap timestamp in ms; returns `( nextLastTap, Just selection )`
when a second tap lands on the same non-empty selection within `doubleTapMs`.
-}
recordTap :
    (Document.Placement -> Bool)
    -> Core.Model
    -> Int
    -> Maybe LastTap
    -> { lastTap : Maybe LastTap, opened : Maybe (Set Int) }
recordTap isLockedBase studio nowMs previousTap =
    let
        selection : Set Int
        selection =
            studio.selection

        isSecondTap : Bool
        isSecondTap =
            case previousTap of
                Just previous ->
                    nowMs - previous.at <= doubleTapMs && selection == previous.selection && not (Set.isEmpty selection)

                Nothing ->
                    False
    in
    if isSecondTap then
        { lastTap = Nothing, opened = openSelection isLockedBase studio }

    else
        { lastTap = Just { at = nowMs, selection = selection }, opened = Nothing }


{-| Whether movement mode should remain open after an update (`otherTabOpened`
is True when switching away to a non-bricks drawer).
-}
keepOpen : Maybe (Set Int) -> Core.Model -> Bool -> Bool
keepOpen opened studio otherTabOpened =
    case opened of
        Just initialSelection ->
            studio.selection == initialSelection && not otherTabOpened

        Nothing ->
            False


{-| Run `step` on the selection without any locked base placements, then restore
the original selection.
-}
withoutLockedBase :
    (Document.Placement -> Bool)
    -> (Core.Model -> ( Core.Model, Cmd Core.Msg, List Core.Event ))
    -> Core.Model
    -> ( Core.Model, Cmd Core.Msg, List Core.Event )
withoutLockedBase isLockedBase step studio =
    let
        selection : Set Int
        selection =
            studio.selection

        lockedIds : Set Int
        lockedIds =
            Core.getPlacements studio
                |> List.filter isLockedBase
                |> List.map .id
                |> Set.fromList

        movable : Set Int
        movable =
            Set.diff selection lockedIds
    in
    if movable == selection then
        step studio

    else
        let
            ( narrowed, cmd1, events1 ) =
                Core.update (Core.Select movable) studio

            ( moved, cmd2, events2 ) =
                step narrowed

            ( restored, cmd3, events3 ) =
                Core.update (Core.Select selection) moved
        in
        ( restored, Cmd.batch [ cmd1, cmd2, cmd3 ], events1 ++ events2 ++ events3 )


{-| Move the selection one `StepSize` step in `direction`, restoring
`builderNudgeSteps` afterwards.
-}
moveSelected : StepSize -> StudioShortcuts.NudgeDirection -> Core.Model -> ( Core.Model, Cmd Core.Msg, List Core.Event )
moveSelected size direction studio =
    let
        move : Core.Model -> ( Core.Model, Cmd Core.Msg, List Core.Event )
        move =
            case direction of
                StudioShortcuts.Up ->
                    Core.raiseSelected

                StudioShortcuts.Down ->
                    Core.lowerSelected

                _ ->
                    Core.update (Core.NudgeSelection (StudioShortcuts.Nudge { direction = direction, fine = False }))

        ( moved, cmd, events ) =
            move (Core.setNudgeSteps (stepDistances size) studio)
    in
    ( Core.setNudgeSteps builderNudgeSteps moved, cmd, events )


{-| Render the movement toolbar above the parts dock.

On narrow viewports (`width < 640`), the toolbar splits into two centered rows
so `Undo`, `Redo`, `Stud`/`½`/`Bit`, and `Done` stay immediately visible on
360–390px phones without hiding controls or requiring horizontal scrolling.

-}
toolbar : ToolbarConfig msg -> Html msg
toolbar cfg =
    let
        enabledIf : Bool -> msg -> Maybe msg
        enabledIf =
            BuilderToolbar.enabledIf

        move : StudioShortcuts.NudgeDirection -> String -> FeatherIcons.Icon -> Html msg
        move direction label icon =
            toolButton label icon (enabledIf cfg.movable (cfg.onMove direction))

        directionButtons : List (Html msg)
        directionButtons =
            [ move StudioShortcuts.Left cfg.moveLeftLabel FeatherIcons.chevronLeft
            , move StudioShortcuts.Right cfg.moveRightLabel FeatherIcons.chevronRight
            , move StudioShortcuts.Away cfg.moveAwayLabel FeatherIcons.chevronUp
            , move StudioShortcuts.Toward cfg.moveTowardLabel FeatherIcons.chevronDown
            , move StudioShortcuts.Up cfg.moveUpLabel FeatherIcons.arrowUp
            , move StudioShortcuts.Down cfg.moveDownLabel FeatherIcons.arrowDown
            ]

        undoButton : Html msg
        undoButton =
            toolButton cfg.undoLabel FeatherIcons.cornerUpLeft (enabledIf cfg.canUndo cfg.onUndo)

        redoButton : Html msg
        redoButton =
            toolButton cfg.redoLabel FeatherIcons.cornerUpRight (enabledIf cfg.canRedo cfg.onRedo)

        doneButton : Html msg
        doneButton =
            toolButton cfg.doneLabel FeatherIcons.check (Just cfg.onClose)

        row : List (Html msg) -> Html msg
        row children =
            div
                [ Attr.style "display" "flex"
                , Attr.style "align-items" "center"
                , Attr.style "justify-content" "safe center"
                , Attr.style "gap" "6px"
                , Attr.style "max-width" "100%"
                , Attr.style "overflow-x" "auto"
                ]
                children
    in
    if BuilderLayout.isNarrow cfg.width then
        div
            [ Attr.attribute "data-testid" "movement-toolbar"
            , Attr.attribute "role" "toolbar"
            , Attr.attribute "aria-label" cfg.toolbarLabel
            , Attr.style "display" "flex"
            , Attr.style "flex-direction" "column"
            , Attr.style "align-items" "center"
            , Attr.style "gap" "6px"
            , Attr.style "flex-shrink" "0"
            , Attr.style "max-width" "100%"
            ]
            [ row directionButtons
            , row [ undoButton, redoButton, stepToggle cfg, doneButton ]
            ]

    else
        div
            [ Attr.attribute "data-testid" "movement-toolbar"
            , Attr.attribute "role" "toolbar"
            , Attr.attribute "aria-label" cfg.toolbarLabel
            , Attr.style "display" "flex"
            , Attr.style "align-items" "center"
            , Attr.style "justify-content" "safe center"
            , Attr.style "gap" "6px"
            , Attr.style "flex-shrink" "0"
            , Attr.style "max-width" "100%"
            , Attr.style "overflow-x" "auto"
            ]
            ([ undoButton, redoButton ]
                ++ directionButtons
                ++ [ stepToggle cfg, doneButton ]
            )


stepToggle : ToolbarConfig msg -> Html msg
stepToggle cfg =
    div
        [ Attr.attribute "role" "group"
        , Attr.attribute "aria-label" cfg.stepGroupLabel
        , Attr.style "display" "flex"
        , Attr.style "flex-shrink" "0"
        , Attr.style "border-radius" "10px"
        , Attr.style "overflow" "hidden"
        , Attr.style "border" "1px solid rgba(255, 255, 255, 0.25)"
        ]
        (List.map (stepButton cfg) Step.all)


stepButton : ToolbarConfig msg -> StepSize -> Html msg
stepButton cfg size =
    let
        selected : Bool
        selected =
            cfg.stepSize == size
    in
    button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" (Step.name cfg.language size)
        , Attr.attribute "aria-pressed"
            (if selected then
                "true"

             else
                "false"
            )
        , Attr.title (Step.tip cfg.language size)
        , onClick (cfg.onSetStepSize size)
        , Attr.style "width" "44px"
        , Attr.style "height" "44px"
        , Attr.style "border" "none"
        , Attr.style "background"
            (if selected then
                "rgba(250, 200, 10, 0.35)"

             else
                "rgba(30, 41, 59, 0.85)"
            )
        , Attr.style "color" "#f8fafc"
        , Attr.style "font-size" "15px"
        , Attr.style "font-weight" "600"
        , Attr.style "cursor" "pointer"
        , Attr.style "touch-action" "manipulation"
        ]
        [ text (Step.label cfg.bitLabel size) ]


toolButton : String -> FeatherIcons.Icon -> Maybe msg -> Html msg
toolButton label icon maybeMsg =
    BuilderToolbar.toolButton
        { label = label
        , icon = icon
        , maybeMsg = maybeMsg
        , xboxConnected = False
        , xboxHint = Nothing
        , testId = Nothing
        }
