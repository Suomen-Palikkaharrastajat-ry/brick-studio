module Game.MoveMode exposing
    ( LastTap
    , StepSize(..)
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
nudge toolbar with `Stud`, `HalfStud`, and `Bit` step sizes, while keeping any
locked starter base in place.
-}

import FeatherIcons
import Html exposing (Html, button, div, text)
import Html.Attributes as Attr
import Html.Events exposing (onClick)
import I18n exposing (Language)
import LDraw.Document as Document
import Set exposing (Set)
import Studio.Core as Core
import Studio.Shortcuts as StudioShortcuts


{-| Step size of movement-mode nudges.
-}
type StepSize
    = Stud
    | HalfStud
    | Bit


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
stepDistances size =
    case size of
        Stud ->
            { horizontal = 20, vertical = 24 }

        HalfStud ->
            { horizontal = 10, vertical = 8 }

        Bit ->
            { horizontal = 1, vertical = 1 }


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
-}
toolbar : ToolbarConfig msg -> Html msg
toolbar cfg =
    let
        enabledIf : Bool -> msg -> Maybe msg
        enabledIf ok msg =
            if ok then
                Just msg

            else
                Nothing

        move : StudioShortcuts.NudgeDirection -> String -> FeatherIcons.Icon -> Html msg
        move direction label icon =
            toolButton label icon (enabledIf cfg.movable (cfg.onMove direction))
    in
    div
        [ Attr.attribute "data-testid" "movement-toolbar"
        , Attr.attribute "role" "toolbar"
        , Attr.attribute "aria-label" cfg.toolbarLabel
        , Attr.style "display" "flex"
        , Attr.style "align-items" "center"
        , Attr.style "justify-content" "safe center"
        , Attr.style "gap" "6px"
        , Attr.style "flex-shrink" "0"
        , Attr.style "overflow-x" "auto"
        ]
        [ if cfg.width >= 640 then
            toolButton cfg.undoLabel FeatherIcons.cornerUpLeft (enabledIf cfg.canUndo cfg.onUndo)

          else
            text ""
        , if cfg.width >= 640 then
            toolButton cfg.redoLabel FeatherIcons.cornerUpRight (enabledIf cfg.canRedo cfg.onRedo)

          else
            text ""
        , move StudioShortcuts.Left cfg.moveLeftLabel FeatherIcons.chevronLeft
        , move StudioShortcuts.Right cfg.moveRightLabel FeatherIcons.chevronRight
        , move StudioShortcuts.Away cfg.moveAwayLabel FeatherIcons.chevronUp
        , move StudioShortcuts.Toward cfg.moveTowardLabel FeatherIcons.chevronDown
        , move StudioShortcuts.Up cfg.moveUpLabel FeatherIcons.arrowUp
        , move StudioShortcuts.Down cfg.moveDownLabel FeatherIcons.arrowDown
        , stepToggle cfg
        , toolButton cfg.doneLabel FeatherIcons.check (Just cfg.onClose)
        ]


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
        (List.map (stepButton cfg) [ Stud, HalfStud, Bit ])


stepButton : ToolbarConfig msg -> StepSize -> Html msg
stepButton cfg size =
    let
        selected : Bool
        selected =
            cfg.stepSize == size
    in
    button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" (stepName cfg.language size)
        , Attr.attribute "aria-pressed"
            (if selected then
                "true"

             else
                "false"
            )
        , Attr.title (stepTip cfg.language size)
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
        [ text (stepLabel cfg.bitLabel size) ]


stepLabel : String -> StepSize -> String
stepLabel bitLabel size =
    case size of
        Stud ->
            "1"

        HalfStud ->
            "½"

        Bit ->
            bitLabel


stepName : Language -> StepSize -> String
stepName lang size =
    case size of
        Stud ->
            I18n.ringStudStep lang

        HalfStud ->
            I18n.ringHalfStudStep lang

        Bit ->
            I18n.ringBitStep lang


stepTip : Language -> StepSize -> String
stepTip lang size =
    case size of
        Stud ->
            I18n.ringStudStepTip lang

        HalfStud ->
            I18n.ringHalfStudStepTip lang

        Bit ->
            I18n.ringBitStepTip lang


toolButton : String -> FeatherIcons.Icon -> Maybe msg -> Html msg
toolButton label icon maybeMsg =
    let
        enabled : Bool
        enabled =
            maybeMsg /= Nothing
    in
    button
        ([ Attr.type_ "button"
         , Attr.attribute "aria-label" label
         , Attr.title label
         , Attr.disabled (not enabled)
         , Attr.style "display" "inline-flex"
         , Attr.style "align-items" "center"
         , Attr.style "justify-content" "center"
         , Attr.style "width" "44px"
         , Attr.style "height" "44px"
         , Attr.style "flex-shrink" "0"
         , Attr.style "border-radius" "10px"
         , Attr.style "border"
            (if enabled then
                "1px solid rgba(255, 255, 255, 0.25)"

             else
                "1px solid rgba(255, 255, 255, 0.08)"
            )
         , Attr.style "background"
            (if enabled then
                "rgba(30, 41, 59, 0.85)"

             else
                "rgba(15, 23, 42, 0.4)"
            )
         , Attr.style "color"
            (if enabled then
                "#f8fafc"

             else
                "#475569"
            )
         , Attr.style "cursor"
            (if enabled then
                "pointer"

             else
                "default"
            )
         , Attr.style "opacity"
            (if enabled then
                "1"

             else
                "0.35"
            )
         , Attr.style "touch-action" "manipulation"
         , Attr.style "transition" "all 0.15s ease"
         ]
            ++ (case maybeMsg of
                    Just msg ->
                        [ onClick msg ]

                    Nothing ->
                        []
               )
        )
        [ icon |> FeatherIcons.withSize 20 |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ] ]
