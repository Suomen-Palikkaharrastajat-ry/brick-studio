module Studio.CoreTest exposing (suite)

{-| Tests for the Studio.Core TEA component.
-}

import Data
import Dict
import Expect
import Gear.Detect as Detect
import Gear.Phase as Phase
import Gear.Types exposing (GearInstance)
import LDraw.Connectivity as Connectivity
import LDraw.Document as Document
import LDraw.Parser as Parser
import LDraw.Resolve exposing (PartStatus(..))
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Render.Camera as Camera
import Set
import String
import Studio.Core as Core
import Studio.DragPlane as DragPlane
import Studio.Edit as Edit exposing (Axis(..))
import Studio.Gizmo as Gizmo exposing (DragHandle(..))
import Studio.Shortcuts as StudioShortcuts exposing (Tool(..))
import Studio.Transform as Transform
import Test exposing (Test, describe, test)
import Time
import Viewport
import Viewport.Shortcuts exposing (KeyEvent)


suite : Test
suite =
    describe "Studio.Core"
        [ test "initializes with empty document and default state" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model, _ ) =
                        Core.init config
                in
                Expect.all
                    [ \m -> Expect.equal (Core.getPlacements m) []
                    , \m -> Expect.equal (Core.hasSelection m) False
                    , \m -> Expect.equal (Core.selectionCount m) 0
                    , \m -> Expect.equal (Core.canUndo m) False
                    , \m -> Expect.equal (Core.canRedo m) False
                    , \m -> Expect.equal m.tool MoveTool
                    ]
                    model
        , test "addPart adds placement and records undo" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, events1 ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0
                in
                Expect.all
                    [ \m -> Expect.equal (List.length (Core.getPlacements m)) 1
                    , \m -> Expect.equal (Core.hasSelection m) True
                    , \m -> Expect.equal (Core.canUndo m) True
                    , \_ -> Expect.equal (List.any isDocChanged events1) True
                    ]
                    model1
        , test "undo and redo step through edits" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( modelUndone, _, _ ) =
                        Core.undo model1

                    ( modelRedone, _, _ ) =
                        Core.redo modelUndone
                in
                Expect.all
                    [ \_ -> Expect.equal (List.length (Core.getPlacements modelUndone)) 0
                    , \_ -> Expect.equal (Core.canRedo modelUndone) True
                    , \_ -> Expect.equal (List.length (Core.getPlacements modelRedone)) 1
                    ]
                    ()
        , test "deleteSelection removes part and supports undo" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( modelDeleted, _, _ ) =
                        Core.deleteSelection model1

                    ( modelRestored, _, _ ) =
                        Core.undo modelDeleted
                in
                Expect.all
                    [ \_ -> Expect.equal (List.length (Core.getPlacements modelDeleted)) 0
                    , \_ -> Expect.equal (List.length (Core.getPlacements modelRestored)) 1
                    ]
                    ()
        , test "clearSelection and selectAll work as expected" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    cleared =
                        Core.clearSelection model1

                    selectedAll =
                        Core.selectAll cleared
                in
                Expect.all
                    [ \_ -> Expect.equal (Core.hasSelection cleared) False
                    , \_ -> Expect.equal (Core.selectionCount selectedAll) 1
                    ]
                    ()
        , test "Escape during a drag restores the document and records no history" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( movedDoc, _ ) =
                        Edit.apply (Edit.Translate (Set.toList model1.selection) (vec3 40 0 0)) model1.document

                    dragging =
                        { model1
                            | document = movedDoc
                            , drag =
                                Just
                                    { kind = PlaneDrag (vec3 0 0 0)
                                    , plane = Nothing
                                    , ids = Set.toList model1.selection
                                    , start = ( 0, 0 )
                                    , lastPoint = ( 0, 0 )
                                    , original = model1.document
                                    , amount = 0
                                    , elevationOffset = 0
                                    , axisLock = Nothing
                                    , modeAnchor = ( 0, 0 )
                                    , baseElevation = 0
                                    , shiftToggle = Nothing
                                    , dwellTime = 0.0
                                    , lastDwellPoint = ( 0, 0 )
                                    , lastDwellStepTime = 0.0
                                    }
                        }

                    ( escaped, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed (pressOn "CANVAS" "Escape"))) dragging

                    originalMatrix =
                        placementMatrix model1
                in
                Expect.all
                    [ \m -> Expect.equal m.drag Nothing
                    , \m -> Expect.equal (placementMatrix m) originalMatrix
                    , \m -> Expect.equal m.history model1.history
                    , \m -> Expect.equal (Core.hasSelection m) True
                    ]
                    escaped
        , test "Escape without a drag clears the selection" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( cleared, _, events ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed (pressOn "CANVAS" "Escape"))) model1
                in
                Expect.all
                    [ \m -> Expect.equal (Core.hasSelection m) False
                    , \m -> Expect.equal m.history model1.history
                    , \_ -> Expect.equal [ Core.SelectionChanged Set.empty ] events
                    ]
                    cleared
        , test "Ctrl Z is ignored while typing in an input" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    typing =
                        pressOn "INPUT" "z"

                    ( after, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed { typing | ctrl = True })) model1
                in
                Expect.all
                    [ \m -> Expect.equal (List.length (Core.getPlacements m)) 1
                    , \m -> Expect.equal (Core.canUndo m) True
                    , \m -> Expect.equal m.history model1.history
                    ]
                    after
        , test "an arrow key turns the selection and records one history entry" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( turned, _, events ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed (pressOn "CANVAS" "ArrowRight"))) model1
                in
                Expect.all
                    [ \m -> Expect.notEqual m.history model1.history
                    , \m -> Expect.notEqual (placementMatrix m) (placementMatrix model1)
                    , \_ -> Expect.equal (List.any isDocChanged events) True
                    ]
                    turned
        , test "a right press during a drag cancels it, restoring the document with no history" <|
            \_ ->
                let
                    model1 =
                        addedPart

                    dragging =
                        draggingModel model1

                    ( cancelled, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.MouseButtonDown 0 0 2 False False)) dragging
                in
                Expect.all
                    [ \m -> Expect.equal m.drag Nothing
                    , \m -> Expect.equal (placementMatrix m) (placementMatrix model1)
                    , \m -> Expect.equal m.history model1.history
                    ]
                    cancelled
        , test "Delete is ignored while help is visible" <|
            \_ ->
                let
                    model1 =
                        addedPart

                    helpOpen =
                        Core.setHelpVisible True model1

                    ( afterDelete, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed (pressOn "CANVAS" "Delete"))) helpOpen
                in
                Expect.all
                    [ \m -> Expect.equal (List.length (Core.getPlacements m)) 1
                    , \m -> Expect.equal m.history model1.history
                    ]
                    afterDelete
        , test "Delete is ignored while a drag is in progress" <|
            \_ ->
                let
                    model1 =
                        addedPart

                    ( afterDelete, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed (pressOn "CANVAS" "Delete")))
                            (draggingModel model1)
                in
                Expect.all
                    [ \m -> Expect.equal (List.length (Core.getPlacements m)) 1
                    , \m -> Expect.equal m.history model1.history
                    , \m -> Expect.notEqual m.drag Nothing
                    ]
                    afterDelete
        , bodyDragSuite
        , gearDropSuite
        , pivotSuite
        , placementSuite
        , noGizmoSuite
        , selectionActionSuite
        , emptyDragPanSuite
        , shiftSnapSuite
        , restingSuite
        , latticeSuite
        , magneticSnapCollisionSuite
        , copyPasteSuite
        , groupLockSuite
        , embeddedBackdropSuite
        ]


{-| Body drags follow the cursor on the working plane.
-}
bodyDragSuite : Test
bodyDragSuite =
    describe "body drag"
        [ test "the first move keeps the part where it was (no jump)" <|
            \_ ->
                let
                    model =
                        grabbedAt [ vec3 0 -24 0 ]

                    ( moved, _, _ ) =
                        moveTo ( 400, 300 ) model
                in
                firstPosition moved |> Expect.equal (Just (vec3 0 -24 0))
        , test "the grabbed point stays under the cursor" <|
            \_ ->
                let
                    model =
                        grabbedAt [ vec3 0 -24 0 ]

                    target =
                        vec3 37 0 -52

                    ( moved, _, _ ) =
                        moveTo (screenOf model target) model
                in
                case firstPosition moved of
                    Just p ->
                        Expect.all
                            [ \_ -> Expect.within (Expect.Absolute 0.51) 37 (Vec3.getX p)
                            , \_ -> Expect.within (Expect.Absolute 0.51) 52 (Vec3.getZ p)
                            , \_ -> Expect.within (Expect.Absolute 1.0e-6) -24 (Vec3.getY p)
                            ]
                            ()

                    Nothing ->
                        Expect.fail "the part vanished"
        , test "dragging screen-right moves camera-right" <|
            \_ ->
                let
                    model =
                        grabbedAt [ vec3 0 -24 0 ]

                    cam =
                        model.viewport.camera

                    ( moved, _, _ ) =
                        moveTo ( 480, 300 ) model
                in
                case firstPosition moved of
                    Just p ->
                        Vec3.dot (Gizmo.toRender p) (vec3 (cos cam.azimuth) 0 -(sin cam.azimuth))
                            |> Expect.greaterThan 5

                    Nothing ->
                        Expect.fail "the part vanished"
        , test "passing beside a tall neighbour does not climb it; overlapping it does" <|
            \_ ->
                let
                    -- lead at 0, a two-brick column (top at Y = -52) at x = 100
                    model =
                        grabbedAt [ vec3 0 -24 0, vec3 100 -24 0, vec3 100 -52 0 ]
                            |> Core.setDragSettles True

                    heightAt x =
                        moveTo (screenOf model (vec3 x 0 0)) model
                            |> (\( m, _, _ ) -> firstPosition m)
                            |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))
                in
                Expect.all
                    [ \_ -> Expect.equal (Just -24) (heightAt 75)
                    , \_ -> Expect.equal (Just -76) (heightAt 100)
                    ]
                    ()
        , test "a ray that misses the plane keeps the last position" <|
            \_ ->
                let
                    model =
                        grabbedAt [ vec3 0 -24 0 ]

                    ( moved, _, _ ) =
                        moveTo ( 400, -5000 ) model
                in
                firstPosition moved |> Expect.equal (Just (vec3 0 -24 0))
        ]


{-| `NoGizmo`: no handles, but a press on a part still picks it up.
-}
noGizmoSuite : Test
noGizmoSuite =
    describe "no-gizmo style"
        [ test "shows no arrows and no rings, under either tool" <|
            \_ ->
                let
                    model =
                        Core.setGizmoStyle Core.NoGizmo addedPart
                in
                Expect.all
                    [ \m -> Expect.equal 0 (List.length (Core.currentHandles m))
                    , \m -> Expect.equal 0 (List.length (Core.currentArcHandles m))
                    , \m -> Expect.equal 0 (List.length (Core.currentArcHandles (Core.setTool RotateTool m)))
                    ]
                    model
        , test "the other styles do show handles for the same selection" <|
            \_ ->
                Expect.all
                    [ \m -> Expect.notEqual 0 (List.length (Core.currentHandles m))
                    , \m -> Expect.notEqual 0 (List.length (Core.currentArcHandles (Core.setGizmoStyle Core.MoveAndRotateGizmo m)))
                    ]
                    addedPart
        , test "a press on the part starts a body drag that moves it" <|
            \_ ->
                let
                    model =
                        aimedAt (vec3 0 -24 0) |> Core.setGizmoStyle Core.NoGizmo

                    ( pressed, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.MouseButtonDown 400 300 0 False False)) model

                    ( moved, _, _ ) =
                        moveTo ( 480, 300 ) { pressed | altHeld = True }

                    cam =
                        model.viewport.camera
                in
                Expect.all
                    [ \_ ->
                        case Maybe.map .kind pressed.drag of
                            Just (PlaneDrag _) ->
                                Expect.pass

                            _ ->
                                Expect.fail "the press did not pick up the part"
                    , \_ ->
                        case firstPosition moved of
                            Just p ->
                                Vec3.dot (Gizmo.toRender p) (vec3 (cos cam.azimuth) 0 -(sin cam.azimuth))
                                    |> Expect.greaterThan 5

                            Nothing ->
                                Expect.fail "the part vanished"
                    ]
                    ()
        ]


{-| A 24T dragged by its body to mesh distance of a fixed 24T, through the
drag path (press, move, release), is turned so its teeth interlock. The turn is
part of the drop's history step: one undo restores the position and the
rotation together, and redo applies both again.
-}
gearDropSuite : Test
gearDropSuite =
    let
        fixedAt =
            vec3 0 -24 0

        startAt =
            vec3 200 -24 0

        meshAt =
            vec3 60 -24 0

        start =
            gearStart fixedAt startAt

        movingId =
            Core.getPlacements start |> List.drop 1 |> List.head |> Maybe.map .id |> Maybe.withDefault -1

        startMatrix =
            matrixOf 1 start

        grabbed =
            gearGrabbed movingId start

        ( mx, my ) =
            screenOf grabbed (Gizmo.toRender meshAt)

        dropped =
            moveTo ( mx, my ) grabbed
                |> (\( m, _, _ ) -> m)
                |> (\m -> Core.update (Core.ViewportMsg (Viewport.MouseUp mx my)) m)
                |> (\( m, _, _ ) -> m)

        droppedMatrix =
            matrixOf 1 dropped
    in
    describe "dropping a gear at mesh distance (drag path)"
        [ test "the drop turns the gear until its teeth interlock" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal Nothing dropped.drag
                    , \_ -> Expect.equal False (approxGearMatrix droppedMatrix startMatrix)
                    , \_ -> Expect.lessThan 0.01 (gearPairWorst dropped)
                    ]
                    ()
        , test "one undo restores both the position and the turn; redo applies both again" <|
            \_ ->
                let
                    undone =
                        Core.undo dropped |> (\( m, _, _ ) -> m)

                    redone =
                        Core.redo undone |> (\( m, _, _ ) -> m)
                in
                Expect.all
                    [ \_ -> Expect.equal True (approxGearMatrix startMatrix (matrixOf 1 undone))
                    , \_ -> Expect.equal True (approxGearMatrix droppedMatrix (matrixOf 1 redone))
                    , \_ -> Expect.equal 2 (List.length (Core.getPlacements redone))
                    ]
                    ()
        ]


{-| A model with a fixed 24T at `fixedAt` and a second 24T at `startAt`, with
gear alignment on and drags keeping the press-time height (there is no support
to settle on in the test).
-}
gearStart : Vec3 -> Vec3 -> Core.Model
gearStart fixedAt startAt =
    let
        config =
            { ldrawBase = "/ldraw"
            , ldrawFallbackBase = ""
            , defaultModelUrl = ""
            , initialHash = ""
            , supportsPointerEvents = True
            , document = Document.empty
            , gridStep = Just 20
            , rotateStep = Just 90
            , snapDistance = Just 24.0
            , collisionMode = Nothing
            }

        ( model0, _ ) =
            Core.init config

        place pos model =
            Core.addPartAt "3648.dat" 14 (Mat4.makeTranslate pos) model |> (\( m, _, _ ) -> m)
    in
    model0
        |> place fixedAt
        |> place startAt
        |> Core.setDragSettles False
        |> Core.setGearAlignment True


{-| The model in the middle of a body drag of the gear `id`, grabbed at its
centre (as `grabbedAt` does for bricks).
-}
gearGrabbed : Int -> Core.Model -> Core.Model
gearGrabbed id model =
    let
        position =
            Core.getPlacements model
                |> List.filter (\p -> p.id == id)
                |> List.head
                |> Maybe.map (\p -> Mat4.transform p.matrix (vec3 0 0 0))
                |> Maybe.withDefault (vec3 0 0 0)

        grab =
            Gizmo.toRender position

        vp =
            model.viewport

        cam =
            vp.camera
    in
    { model
        | viewport = Viewport.captureDrag { vp | camera = { cam | target = grab }, mousePressed = True }
        , selection = Set.singleton id
        , altHeld = True
        , drag =
            Just
                { kind = PlaneDrag grab
                , plane = Nothing
                , ids = [ id ]
                , start = ( 400, 300 )
                , lastPoint = ( 400, 300 )
                , original = model.document
                , amount = 0
                , elevationOffset = 0
                , axisLock = Nothing
                , modeAnchor = ( 400, 300 )
                , baseElevation = 0
                , shiftToggle = Nothing
                , dwellTime = 0.0
                , lastDwellPoint = ( 400, 300 )
                , lastDwellStepTime = 0.0
                }
    }


{-| The worst tooth fraction of the mesh between the two gears of a model.
-}
gearPairWorst : Core.Model -> Float
gearPairWorst model =
    let
        gears : List GearInstance
        gears =
            Detect.extractGears Data.gearParts (Document.toLines model.document) model.viewport.partCache
    in
    case gears of
        [ a, b ] ->
            let
                fixed =
                    if Vec3.length (Vec3.sub (Phase.gearFrame a).centre (vec3 0 -24 0)) < 1 then
                        a

                    else
                        b

                moving =
                    if fixed == a then
                        b

                    else
                        a
            in
            Phase.meshConstraints { fixed = fixed, moving = moving }
                |> Maybe.andThen
                    (\options ->
                        options
                            |> List.map (\c -> max c.fixedFraction (abs c.movingResidual / c.movingPitch))
                            |> List.minimum
                    )
                |> Maybe.withDefault 1

        _ ->
            1


matrixOf : Int -> Core.Model -> Mat4
matrixOf index model =
    Core.getPlacements model |> List.drop index |> List.head |> Maybe.map .matrix |> Maybe.withDefault Mat4.identity


{-| Two placement matrices are the same map, to within a small tolerance.
-}
approxGearMatrix : Mat4 -> Mat4 -> Bool
approxGearMatrix a b =
    List.all
        (\p -> Vec3.distance (Mat4.transform a p) (Mat4.transform b p) < 1.0e-3)
        [ vec3 1 2 3, vec3 -5 4 7, vec3 0 0 10 ]


{-| The host-button actions on the selection.
-}
selectionActionSuite : Test
selectionActionSuite =
    let
        undoDepth m =
            List.length m.history.undo

        oneEdit name edit check =
            test name <|
                \_ ->
                    let
                        ( after, _, events ) =
                            edit addedPart
                    in
                    Expect.all
                        [ \m -> Expect.equal (undoDepth addedPart + 1) (undoDepth m)
                        , \m -> check (Maybe.map .matrix (List.head (Core.getPlacements m)))
                        , \_ -> Expect.equal True (List.any isDocChanged events)
                        ]
                        after

        before =
            placementMatrix addedPart

        position =
            Maybe.map (\mat -> Mat4.transform mat (vec3 0 0 0))
    in
    describe "selection actions"
        [ oneEdit "turnSelected TurnLeft turns the part and records one entry"
            (Core.turnSelected StudioShortcuts.TurnLeft)
            (\m -> Expect.notEqual before m)
        , oneEdit "turnSelected TurnRight turns the part and records one entry"
            (Core.turnSelected StudioShortcuts.TurnRight)
            (\m -> Expect.notEqual before m)
        , oneEdit "turnSelected TipForward tips the part and records one entry"
            (Core.turnSelected StudioShortcuts.TipForward)
            (\m -> Expect.notEqual before m)
        , oneEdit "raiseSelected lifts the part one step (LDraw up is -Y)"
            Core.raiseSelected
            (\m -> Expect.equal (Just (vec3 0 -32 0)) (position m))
        , oneEdit "lowerSelected lowers the part one step"
            Core.lowerSelected
            (\m -> Expect.equal (Just (vec3 0 -16 0)) (position m))
        , test "left then right turns back to the start" <|
            \_ ->
                addedPart
                    |> Core.turnSelected StudioShortcuts.TurnLeft
                    |> (\( m, _, _ ) -> Core.turnSelected StudioShortcuts.TurnRight m)
                    |> (\( m, _, _ ) -> placementMatrix m)
                    |> Maybe.map Mat4.toRecord
                    |> Maybe.map (\r -> [ r.m11, r.m13, r.m31, r.m33 ] |> List.map (\v -> toFloat (round (v * 1000)) / 1000))
                    |> Expect.equal (Maybe.map (Mat4.toRecord >> (\r -> [ r.m11, r.m13, r.m31, r.m33 ])) before)
        , test "the actions do nothing during a drag" <|
            \_ ->
                let
                    dragging =
                        draggingModel addedPart

                    ( after, _, _ ) =
                        Core.raiseSelected dragging
                in
                Expect.equal dragging.history after.history
        , test "the actions do nothing without a selection" <|
            \_ ->
                let
                    empty =
                        Core.clearSelection addedPart

                    ( after, _, _ ) =
                        Core.turnSelected StudioShortcuts.TurnLeft empty
                in
                Expect.equal empty.history after.history
        , test "fine mode nudges by 1 LDU; off, by the grid step" <|
            \_ ->
                let
                    start =
                        position (placementMatrix addedPart) |> Maybe.withDefault (vec3 0 0 0)

                    nudgedBy on =
                        Core.setFineMove on addedPart
                            |> Core.update (Core.NudgeSelection (StudioShortcuts.Nudge { direction = StudioShortcuts.Right, fine = False }))
                            |> (\( m, _, _ ) -> position (placementMatrix m))
                            |> Maybe.map (\v -> round (Vec3.length (Vec3.sub v start)))
                in
                Expect.equal ( nudgedBy True, nudgedBy False ) ( Just 1, Just 20 )
        , test "fine mode does not touch the selection, history or Shift state" <|
            \_ ->
                let
                    fine =
                        Core.setFineMove True addedPart
                in
                Expect.all
                    [ \m -> Expect.equal True (Core.fineMove m)
                    , \m -> Expect.equal addedPart.selection m.selection
                    , \m -> Expect.equal addedPart.history m.history
                    , \m -> Expect.equal False m.shiftHeld
                    ]
                    fine
        , test "fine mode persists across selection changes and can be switched off" <|
            \_ ->
                let
                    fine =
                        Core.setFineMove True addedPart
                            |> Core.clearSelection
                in
                Expect.all
                    [ \m -> Expect.equal True (Core.fineMove m)
                    , \m -> Expect.equal False (Core.fineMove (Core.setFineMove False m))
                    ]
                    fine
        ]


{-| One brick at `position`, selected, with the camera aimed at its top so the
centre pixel (400, 300) is on it.
-}
aimedAt : Vec3 -> Core.Model
aimedAt position =
    let
        model =
            loadedAt [ position ]

        firstId =
            Document.placements model.document |> List.head |> Maybe.map .id |> Maybe.withDefault 0

        vp =
            model.viewport

        cam =
            vp.camera
    in
    { model
        | viewport = { vp | camera = { cam | target = Gizmo.toRender position } }
        , selection = Set.singleton firstId
    }


{-| The camera slides onto a part the user clicks, and only then.
-}
pivotSuite : Test
pivotSuite =
    let
        send msg model =
            Core.update (Core.ViewportMsg msg) model |> (\( m, _, _ ) -> m)

        clickAt ( x, y ) model =
            model
                |> send (Viewport.MouseButtonDown x y 0 False False)
                |> send (Viewport.MouseUp x y)
                |> (\m -> settle ( m, Cmd.none, [] ))

        clickThird model =
            clickAt (screenOf model (vec3 80 0 0)) model

        orientation m =
            ( m.viewport.camera.azimuth, m.viewport.camera.elevation, m.viewport.camera.distance )

        unmoved before after =
            Expect.equal ( before.viewport.camera.target, orientation before ) ( after.viewport.camera.target, orientation after )
    in
    describe "the camera follows a clicked part"
        [ test "clicking a part slides the view onto it without turning or zooming" <|
            \_ ->
                let
                    model =
                        loadedBricks

                    clicked =
                        clickThird model
                in
                Expect.all
                    [ \m -> Expect.equal (Set.singleton 2) m.selection
                    , \m -> Expect.within (Expect.Absolute 1.0e-3) 80 (Vec3.getX m.viewport.camera.target)
                    , \m -> Expect.equal (orientation model) (orientation m)
                    , \m ->
                        Vec3.distance
                            (Vec3.add (Camera.position model.viewport.camera) (Vec3.sub m.viewport.camera.target model.viewport.camera.target))
                            (Camera.position m.viewport.camera)
                            |> Expect.within (Expect.Absolute 1.0e-6) 0
                    ]
                    clicked
        , test "deselecting keeps the pivot; Fit View recentres" <|
            \_ ->
                let
                    model =
                        loadedBricks

                    selected =
                        clickThird model

                    ( cleared, _, _ ) =
                        Core.update Core.ClearSelection selected

                    ( fitted, _, _ ) =
                        Core.update Core.FitView selected
                in
                Expect.all
                    [ \_ -> Expect.equal selected.viewport.camera.target cleared.viewport.camera.target
                    , \_ -> Expect.equal model.viewport.camera.target fitted.viewport.camera.target
                    ]
                    ()
        , test "a host selection change does not move the camera" <|
            \_ ->
                Core.update (Core.Select (Set.singleton 2)) loadedBricks
                    |> settle
                    |> unmoved loadedBricks
        , test "selectAll does not move the camera" <|
            \_ ->
                ( Core.selectAll loadedBricks, Cmd.none, [] )
                    |> settle
                    |> unmoved loadedBricks
        , test "adding a part does not move a camera the user has moved" <|
            \_ ->
                let
                    manual =
                        manualCamera loadedBricks
                in
                Core.addPart "3001.dat" 14 (vec3 200 0 0) manual
                    |> settle
                    |> unmoved manual
        , test "adding a part while the camera still auto-fits re-frames the whole model" <|
            \_ ->
                let
                    ( fitted, _ ) =
                        Core.fitView (Core.addPart "3001.dat" 14 (vec3 400 0 0) loadedBricks |> settle)
                in
                Core.addPart "3001.dat" 14 (vec3 400 0 0) loadedBricks
                    |> settle
                    |> Expect.all
                        [ \m -> Expect.equal Viewport.CameraAutoFit m.viewport.cameraMode
                        , \m -> Expect.equal fitted.viewport.camera m.viewport.camera
                        , \m -> Expect.notEqual loadedBricks.viewport.camera.target m.viewport.camera.target
                        ]
        , test "a keyboard move, a turn and undo do not move the camera" <|
            \_ ->
                let
                    model =
                        { loadedBricks | selection = Set.singleton 2 }

                    after =
                        model
                            |> Core.raiseSelected
                            |> (\( m, _, _ ) -> Core.turnSelected StudioShortcuts.TurnLeft m)
                            |> (\( m, _, _ ) -> Core.undo m)
                            |> settle
                in
                Expect.all
                    [ \m -> Expect.notEqual model.history m.history
                    , unmoved model
                    ]
                    after
        , test "no re-pivot during a drag, nor on the drop" <|
            \_ ->
                let
                    model =
                        grabbedAt [ vec3 0 -24 0, vec3 100 -24 0 ]

                    ( moved, _, _ ) =
                        moveTo (screenOf model (vec3 40 0 0)) model

                    dropped =
                        Core.update (Core.ViewportMsg (Viewport.MouseUp 0 0)) moved |> settle
                in
                Expect.all
                    [ \_ -> Expect.equal model.viewport.camera.target moved.viewport.camera.target
                    , \_ -> Expect.equal Nothing dropped.drag
                    , \_ -> Expect.notEqual (firstPosition model) (firstPosition dropped)
                    , \_ -> Expect.equal model.viewport.camera.target dropped.viewport.camera.target
                    ]
                    ()
        ]


{-| Hosts placing parts themselves: explicit-origin adds, drags that keep their
height, and free spots for new parts.
-}
placementSuite : Test
placementSuite =
    let
        added =
            loadedAt []
                |> Core.addPart "3001.dat" 14 (vec3 0 0 0)
                |> (\( m, _, _ ) -> m)

        positions model =
            Core.getPlacements model |> List.map (\p -> Mat4.transform p.matrix (vec3 0 0 0))

        -- The test geometry: a 20 x 24 x 20 box hanging below the origin.
        boxAt p =
            { min = Vec3.add p (vec3 -10 0 -10), max = Vec3.add p (vec3 10 24 10) }

        clashes model =
            let
                boxes =
                    List.map boxAt (positions model)
            in
            List.indexedMap
                (\i a -> List.indexedMap (\j b -> i < j && DragPlane.boxesOverlap a b) boxes)
                boxes
                |> List.concat
                |> List.any identity

        addFree model =
            Core.addPart "3001.dat" 14 (Core.freeSpotFor "3001.dat" model) model |> (\( m, _, _ ) -> m)

        raised =
            Core.addPartAt "3001.dat" 14 (Mat4.makeTranslate3 0 -60 0) (loadedAt [])
                |> (\( m, _, _ ) -> m)
    in
    describe "host placement"
        [ test "addPartAt keeps the given origin (no ground resting) and selects the part" <|
            \_ ->
                Expect.all
                    [ \m -> Expect.equal [ vec3 0 -60 0 ] (positions m)
                    , \m -> Expect.equal 1 (Core.selectionCount m)
                    , \m -> Expect.equal True (Core.canUndo m)
                    ]
                    raised
        , test "addPart still rests on the ground" <|
            \_ -> positions added |> Expect.equal [ vec3 0 -24 0 ]
        , test "with drag settling off (default), a horizontal body drag keeps the press-time height" <|
            \_ ->
                let
                    model =
                        grabbedAt [ vec3 0 -90 0, vec3 0 -24 0 ]
                in
                model
                    |> moveTo
                        (Gizmo.project model.viewport.camera model.viewport.width model.viewport.height (vec3 40 90 0)
                            |> Maybe.withDefault ( -1, -1 )
                        )
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getY p) ))
                    |> Expect.equal (Just ( 40, -90 ))
        , test "with drag settling on, the same drag settles onto the support" <|
            \_ ->
                grabbedAt [ vec3 0 -90 0, vec3 0 -24 0 ]
                    |> Core.setDragSettles True
                    |> moveTo ( 400, 300 )
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))
                    |> Expect.equal (Just -48)
        , test "the first free spot in an empty scene is under the camera target, on the ground" <|
            \_ ->
                let
                    model =
                        loadedAt []

                    target =
                        model.viewport.camera.target

                    spot =
                        Core.freeSpotFor "3001.dat" model
                in
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 0.5) (Vec3.getX target) (Vec3.getX spot)
                    , \_ -> Expect.within (Expect.Absolute 0.5) -(Vec3.getZ target) (Vec3.getZ spot)
                    , \_ -> Expect.equal 0 (Vec3.getY spot)
                    ]
                    ()
        , test "parts added at free spots never overlap, and stay next to each other" <|
            \_ ->
                let
                    model =
                        List.foldl (\_ m -> addFree m) added (List.range 1 6)
                in
                Expect.all
                    [ \m -> Expect.equal 7 (List.length (Core.getPlacements m))
                    , \m -> Expect.equal False (clashes m)
                    , \m ->
                        positions m
                            |> List.map (\p -> max (abs (Vec3.getX p)) (abs (Vec3.getZ p)))
                            |> List.maximum
                            |> Maybe.withDefault 0
                            |> Expect.atMost 200
                    ]
                    model
        , test "the free spot starts next to the selection" <|
            \_ ->
                let
                    model =
                        loadedAt [ vec3 200 -24 0 ] |> (\m -> { m | selection = Set.singleton 0 })

                    spot =
                        Core.freeSpotFor "3001.dat" model
                in
                Vec3.distance spot (vec3 200 0 0) |> Expect.within (Expect.Absolute 0.5) 20
        , test "free spot ignores submodel-local children of a distant group" <|
            \_ ->
                let
                    model =
                        groupedAt [ vec3 1000 -24 0, vec3 200 -48 0, vec3 220 -24 0 ]

                    vp =
                        model.viewport

                    camera =
                        vp.camera

                    atOrigin =
                        { model | viewport = { vp | camera = { camera | target = vec3 0 0 0 } } }

                    spot =
                        Core.freeSpotForPlacement "3001.dat" (Mat4.makeTranslate3 0 -24 0) atOrigin
                            |> (\matrix -> Mat4.transform matrix (vec3 0 0 0))
                in
                Vec3.distance spot (vec3 0 -24 0)
                    |> Expect.within (Expect.Absolute 0.01) 0
        , test "a nonzero body drag ignores grouped children as supports and collision targets" <|
            \_ ->
                let
                    model =
                        groupedAt [ vec3 0 -24 0, vec3 200 -48 0, vec3 220 -24 0 ]
                            |> grabLead (vec3 0 -24 0)
                            |> Core.setCollisionMode Connectivity.CollisionStrict

                    moved =
                        -- At X = -20 the brick overlaps the X/Z footprint of
                        -- the group's phantom local child at (-10, -12, 0).
                        moveTo (screenOf model (vec3 -20 0 0)) model |> (\( m, _, _ ) -> m)
                in
                Expect.all
                    [ \m ->
                        case firstPosition m of
                            Just position ->
                                Vec3.distance position (vec3 -20 -24 0)
                                    |> Expect.within (Expect.Absolute 0.01) 0

                            Nothing ->
                                Expect.fail "the dragged placement has no position"
                    , \m -> Expect.equal Set.empty m.collidingPlacements
                    ]
                    moved
        , test "freeSpotForPlacement keeps the given height" <|
            \_ ->
                Core.freeSpotForPlacement "3001.dat" (Mat4.makeTranslate3 0 -60 0) raised
                    |> (\m -> Mat4.transform m (vec3 0 0 0))
                    |> Expect.all
                        [ \p -> Expect.equal -60 (Vec3.getY p)
                        , \p -> Expect.equal False (DragPlane.boxesOverlap (boxAt p) (boxAt (vec3 0 -60 0)))
                        ]
        ]


{-| The same model with a camera the user has moved (no auto-fit).
-}
manualCamera : Core.Model -> Core.Model
manualCamera model =
    let
        vp =
            model.viewport
    in
    { model | viewport = { vp | cameraMode = Viewport.CameraManual } }


{-| Three 3001 bricks at x = 0, 40, 80 (ids 0..2 in placement order), loaded
with real (tiny) geometry so the viewport has bounds and a scene.
-}
loadedBricks : Core.Model
loadedBricks =
    loadedAt [ vec3 0 -24 0, vec3 40 -24 0, vec3 80 -24 0 ]


loadedAt : List Vec3 -> Core.Model
loadedAt positions =
    let
        doc =
            List.foldl
                (\pos d -> Document.addPlacement "" { part = "3001.dat", color = 4, matrix = Mat4.makeTranslate pos } d |> Tuple.first)
                Document.empty
                positions

        ( model0, _ ) =
            Core.init
                { ldrawBase = "/ldraw"
                , ldrawFallbackBase = ""
                , defaultModelUrl = ""
                , initialHash = ""
                , supportsPointerEvents = True
                , document = Document.empty
                , gridStep = Just 1
                , rotateStep = Just 90
                , snapDistance = Just 24.0
                , collisionMode = Nothing
                }

        geometry =
            Parser.parseFile "4 16 -10 0 -10 10 0 -10 10 0 10 -10 0 10\n4 16 -10 24 -10 10 24 -10 10 24 10 -10 24 10"

        vp =
            model0.viewport

        ( loadedViewport, _, _ ) =
            Viewport.loadDocument doc { vp | partCache = Dict.insert "3001.dat" (Loaded geometry) vp.partCache }
    in
    { model0 | viewport = loadedViewport, document = doc }


{-| Three test bricks, with the last two grouped into a distant assembly. Their
local placements straddle the origin, where treating them as world-space
placements would create phantom obstacles, supports and collisions.
-}
groupedAt : List Vec3 -> Core.Model
groupedAt positions =
    let
        model =
            loadedAt positions

        doc =
            Document.groupIntoSubmodel "assembly.ldr" [ 1, 2 ] model.document

        ( loadedViewport, _, _ ) =
            Viewport.loadDocument doc model.viewport
    in
    { model | document = doc, viewport = loadedViewport }


{-| Two 2×2 assemblies made from pairs of 3004s, matching the current Playground
stacking repro. The upper group starts one stud off in X; its local child
placements are at Z = ±10.
-}
stackedGroups : ( Core.Model, Int, Int )
stackedGroups =
    let
        addAt position doc =
            Document.addPlacement ""
                { part = "3004.dat", color = 4, matrix = Mat4.makeTranslate position }
                doc
                |> Tuple.first

        withChildren =
            Document.empty
                |> addAt (vec3 0 -24 30)
                |> addAt (vec3 0 -24 50)
                |> addAt (vec3 -20 -48 30)
                |> addAt (vec3 -20 -48 50)

        firstGrouped =
            Document.groupIntoSubmodel "first-group.ldr" [ 0, 1 ] withChildren

        document =
            Document.groupIntoSubmodel "second-group.ldr" [ 2, 3 ] firstGrouped

        firstReference =
            Document.mainPlacements document
                |> List.filter (.part >> (==) "first-group.ldr")
                |> List.head
                |> Maybe.map .id
                |> Maybe.withDefault -1

        secondReference =
            Document.mainPlacements document
                |> List.filter (.part >> (==) "second-group.ldr")
                |> List.head
                |> Maybe.map .id
                |> Maybe.withDefault -1

        ( model0, _ ) =
            Core.init
                { ldrawBase = "/ldraw"
                , ldrawFallbackBase = ""
                , defaultModelUrl = ""
                , initialHash = ""
                , supportsPointerEvents = True
                , document = Document.empty
                , gridStep = Just 20
                , rotateStep = Just 90
                , snapDistance = Just 24.0
                , collisionMode = Nothing
                }

        brickGeometry =
            Parser.parseFile
                (String.join "\n"
                    [ "4 16 -20 0 -10 20 0 -10 20 0 10 -20 0 10"
                    , "4 16 -20 24 -10 20 24 -10 20 24 10 -20 24 10"
                    , "1 16 -10 0 0 1 0 0 0 1 0 0 0 1 stud.dat"
                    , "1 16 10 0 0 1 0 0 0 1 0 0 0 1 stud.dat"
                    , "1 16 -10 4 0 1 0 0 0 -5 0 0 0 1 stud3.dat"
                    , "1 16 10 4 0 1 0 0 0 -5 0 0 0 1 stud3.dat"
                    ]
                )

        studGeometry =
            Parser.parseFile "4 16 -6 0 -6 6 0 -6 6 0 6 -6 0 6"

        stud3Geometry =
            Parser.parseFile "4 16 -6 0 -6 6 0 -6 6 4 6 -6 4 6"

        vp =
            model0.viewport

        ( loadedViewport, _, _ ) =
            Viewport.loadDocument document
                { vp
                    | partCache =
                        vp.partCache
                            |> Dict.insert "3004.dat" (Loaded brickGeometry)
                            |> Dict.insert "stud.dat" (Loaded studGeometry)
                            |> Dict.insert "stud3.dat" (Loaded stud3Geometry)
                }
    in
    ( { model0 | document = document, viewport = loadedViewport }, firstReference, secondReference )


{-| Bricks loaded at `positions`, the first one grabbed at its top centre (render
space) as a body drag with the centre pixel as the press point. Alt is held so
the stud solver stays out of the measurements.
-}
grabbedAt : List Vec3 -> Core.Model
grabbedAt positions =
    grabLead (List.head positions |> Maybe.withDefault (vec3 0 0 0)) (loadedAt positions)


{-| Bricks loaded at `positions`, with multiple placements in `groupIds` selected
and dragged together as a group, lead brick grabbed at its top centre.
-}
grabbedGroupAt : Int -> List Vec3 -> Core.Model
grabbedGroupAt count positions =
    let
        model =
            loadedAt positions

        groupIds =
            Document.placements model.document |> List.take count |> List.map .id

        leadPos =
            List.head positions |> Maybe.withDefault (vec3 0 0 0)

        grab =
            Gizmo.toRender leadPos

        vp =
            model.viewport

        cam =
            vp.camera
    in
    { model
        | viewport = Viewport.captureDrag { vp | camera = { cam | target = grab }, mousePressed = True }
        , selection = Set.fromList groupIds
        , altHeld = True
        , drag =
            Just
                { kind = PlaneDrag grab
                , plane = Nothing
                , ids = groupIds
                , start = ( 400, 300 )
                , lastPoint = ( 400, 300 )
                , original = model.document
                , amount = 0
                , elevationOffset = 0
                , axisLock = Nothing
                , modeAnchor = ( 400, 300 )
                , baseElevation = 0
                , shiftToggle = Nothing
                , dwellTime = 0.0
                , lastDwellPoint = ( 400, 300 )
                , lastDwellStepTime = 0.0
                }
    }


placementYAt : Int -> Core.Model -> Maybe Float
placementYAt index model =
    Core.getPlacements model
        |> List.drop index
        |> List.head
        |> Maybe.map (\p -> toFloat (round (Vec3.getY (Transform.position p.matrix))))


{-| `model` with its first placement grabbed at its origin `lead` (LDraw), as
`grabbedAt` does.
-}
grabLead : Vec3 -> Core.Model -> Core.Model
grabLead lead model =
    let
        firstId =
            Document.placements model.document |> List.head |> Maybe.map .id |> Maybe.withDefault 0

        grab =
            -- The brick's top face: its origin (geometry spans Y 0..24 below it).
            Gizmo.toRender lead

        -- Aim the camera at the grab point so the centre pixel is on it.
        vp =
            model.viewport

        cam =
            vp.camera
    in
    { model
        | viewport = Viewport.captureDrag { vp | camera = { cam | target = grab }, mousePressed = True }
        , selection = Set.singleton firstId
        , altHeld = True
        , drag =
            Just
                { kind = PlaneDrag grab
                , plane = Nothing
                , ids = [ firstId ]
                , start = ( 400, 300 )
                , lastPoint = ( 400, 300 )
                , original = model.document
                , amount = 0
                , elevationOffset = 0
                , axisLock = Nothing
                , modeAnchor = ( 400, 300 )
                , baseElevation = 0
                , shiftToggle = Nothing
                , dwellTime = 0.0
                , lastDwellPoint = ( 400, 300 )
                , lastDwellStepTime = 0.0
                }
    }


{-| Run any camera glide (`Viewport.pivotOn`) to the end.
-}
settle : ( Core.Model, Cmd Core.Msg, List Core.Event ) -> Core.Model
settle ( model, _, _ ) =
    let
        frame ms m =
            Core.update (Core.ViewportMsg (Viewport.AnimationFrame (Time.millisToPosix ms))) m
                |> (\( next, _, _ ) -> next)
    in
    model |> frame 0 |> frame 1000


moveTo : ( Float, Float ) -> Core.Model -> ( Core.Model, Cmd Core.Msg, List Core.Event )
moveTo ( x, y ) model =
    Core.update (Core.ViewportMsg (Viewport.MouseMove x y)) model


{-| The pixel where a render-space point on the grab plane (Y = 24) appears;
`point`'s own Y is ignored.
-}
screenOf : Core.Model -> Vec3 -> ( Float, Float )
screenOf model point =
    Gizmo.project model.viewport.camera model.viewport.width model.viewport.height (Vec3.setY 24 point)
        |> Maybe.withDefault ( -1, -1 )


firstPosition : Core.Model -> Maybe Vec3
firstPosition model =
    Core.getPlacements model
        |> List.head
        |> Maybe.map (\p -> Mat4.transform p.matrix (vec3 0 0 0))


{-| A model with one 3001 brick added and selected.
-}
addedPart : Core.Model
addedPart =
    let
        config =
            { ldrawBase = "/ldraw"
            , ldrawFallbackBase = ""
            , defaultModelUrl = ""
            , initialHash = ""
            , supportsPointerEvents = True
            , document = Document.empty
            , gridStep = Just 20
            , rotateStep = Just 90
            , snapDistance = Just 24.0
            , collisionMode = Nothing
            }

        ( model0, _ ) =
            Core.init config

        ( model1, _, _ ) =
            Core.addPart "3001.dat" 14 (vec3 0 0 0) model0
    in
    model1


{-| The model in the middle of a gizmo drag that has moved the selection 40 LDU.
-}
draggingModel : Core.Model -> Core.Model
draggingModel model1 =
    let
        ( movedDoc, _ ) =
            Edit.apply (Edit.Translate (Set.toList model1.selection) (vec3 40 0 0)) model1.document
    in
    { model1
        | document = movedDoc
        , viewport = Viewport.captureDrag model1.viewport
        , drag =
            Just
                { kind = PlaneDrag (vec3 0 0 0)
                , plane = Nothing
                , ids = Set.toList model1.selection
                , start = ( 0, 0 )
                , lastPoint = ( 0, 0 )
                , original = model1.document
                , amount = 0
                , elevationOffset = 0
                , axisLock = Nothing
                , modeAnchor = ( 0, 0 )
                , baseElevation = 0
                , shiftToggle = Nothing
                , dwellTime = 0.0
                , lastDwellPoint = ( 0, 0 )
                , lastDwellStepTime = 0.0
                }
    }


placementMatrix : Core.Model -> Maybe Mat4
placementMatrix model =
    Core.getPlacements model
        |> List.head
        |> Maybe.map .matrix


pressOn : String -> String -> KeyEvent
pressOn tag key =
    { key = key
    , shift = False
    , ctrl = False
    , meta = False
    , alt = False
    , repeat = False
    , targetTag = tag
    , targetEditable = False
    , targetRole = ""
    }


isDocChanged : Core.Event -> Bool
isDocChanged ev =
    case ev of
        Core.DocumentChanged _ ->
            True

        _ ->
            False


{-| `DragPartsOrPan`: a plain left drag on empty canvas pans, like Shift + drag.
-}
emptyDragPanSuite : Test
emptyDragPanSuite =
    let
        withMode mode =
            aimedAt (vec3 0 -24 0) |> Core.setGizmoStyle Core.NoGizmo |> Core.setDragMode mode

        send msg model =
            Core.update (Core.ViewportMsg msg) model |> (\( m, _, _ ) -> m)

        -- (10, 10) is empty canvas: the brick is in the middle of the view.
        dragEmpty mode =
            let
                pressed =
                    send (Viewport.MouseButtonDown 10 10 0 False False) (withMode mode)
            in
            ( pressed, send (Viewport.MouseMove 70 40) pressed )

        touchEmpty mode =
            let
                pressed =
                    send (Viewport.PointerTouchStart { id = 1, x = 10, y = 10 }) (withMode mode)
            in
            ( pressed, send (Viewport.PointerTouchMove { id = 1, x = 70, y = 40 }) pressed )

        pans ( before, after ) =
            Expect.all
                [ \_ -> Expect.notEqual before.viewport.camera.target after.viewport.camera.target
                , \_ -> Expect.within (Expect.Absolute 1.0e-9) before.viewport.camera.azimuth after.viewport.camera.azimuth
                , \_ -> Expect.equal Nothing after.drag
                ]
                ()

        orbits ( before, after ) =
            Expect.greaterThan 1.0e-6 (abs (before.viewport.camera.azimuth - after.viewport.camera.azimuth))
    in
    describe "drag on empty canvas pans (DragPartsOrPan)"
        [ test "the mouse pans" <|
            \_ -> pans (dragEmpty (Core.DragPartsOrPan Core.OneFingerOrbits))
        , test "the default mode still orbits" <|
            \_ -> orbits (dragEmpty Core.DragPartsOrOrbit)
        , test "a click on empty canvas still clears the selection" <|
            \_ ->
                withMode (Core.DragPartsOrPan Core.OneFingerOrbits)
                    |> send (Viewport.MouseButtonDown 10 10 0 False False)
                    |> send (Viewport.MouseUp 10 10)
                    |> Core.hasSelection
                    |> Expect.equal False
        , test "a press on the part still picks it up" <|
            \_ ->
                withMode (Core.DragPartsOrPan Core.OneFingerOrbits)
                    |> send (Viewport.MouseButtonDown 400 300 0 False False)
                    |> .drag
                    |> Maybe.map .kind
                    |> (\kind ->
                            case kind of
                                Just (PlaneDrag _) ->
                                    Expect.pass

                                _ ->
                                    Expect.fail "the press did not pick up the part"
                       )
        , test "OneFingerOrbits: one finger on empty canvas orbits" <|
            \_ -> orbits (touchEmpty (Core.DragPartsOrPan Core.OneFingerOrbits))
        , test "OneFingerPans: one finger on empty canvas pans" <|
            \_ -> pans (touchEmpty (Core.DragPartsOrPan Core.OneFingerPans))
        , test "when a brick is selected, tapping empty canvas with one finger clears the selection" <|
            \_ ->
                withMode (Core.DragPartsOrPan Core.OneFingerPans)
                    |> send (Viewport.PointerTouchStart { id = 1, x = 10, y = 10 })
                    |> send (Viewport.PointerTouchEnd 1)
                    |> Core.hasSelection
                    |> Expect.equal False
        ]


{-| Shift in `DragPartsOrPan` hosts (Play): a Shift + press on a part grabs it
and body drags prefer the closest snap candidate; a Shift + press on empty
canvas pans. FineMove is the separate unsnapped 1 LDU mode.
-}
shiftSnapSuite : Test
shiftSnapSuite =
    let
        shiftKey =
            let
                keyDown =
                    pressOn "BODY" "Shift"
            in
            { keyDown | shift = True }

        shiftDown model =
            Core.update (Core.ViewportMsg (Viewport.KeyPressed shiftKey)) model
                |> (\( m, _, _ ) -> m)

        shiftUp model =
            Core.update (Core.KeyUp "Shift") model
                |> (\( m, _, _ ) -> m)

        send msg model =
            Core.update (Core.ViewportMsg msg) model |> (\( m, _, _ ) -> m)

        -- The brick at the origin, grabbed at its top centre on a 20 LDU grid.
        -- The cursor aims at X = 37, which the regular grid rounds to 40.
        grabbed mode =
            grabbedAt [ vec3 0 -24 0 ]
                |> Core.setGridStep 20
                |> Core.setDragMode mode

        xAfterMove model =
            moveTo (screenOf model (vec3 37 0 -52)) model
                |> (\( m, _, _ ) -> firstPosition m)
                |> Maybe.map Vec3.getX

        xIs expected model =
            case xAfterMove model of
                Just x ->
                    Expect.within (Expect.Absolute 0.51) expected x

                Nothing ->
                    Expect.fail "the part vanished"

        -- The brick aimed at, selected, in a host's mode.
        aimed mode =
            aimedAt (vec3 0 -24 0)
                |> Core.setGizmoStyle Core.NoGizmo
                |> Core.setDragMode mode

        partsOrPan =
            Core.DragPartsOrPan Core.OneFingerOrbits
    in
    describe "Shift fine move / bit-drag (DragPartsOrPan)"
        [ test "Shift held before a body drag moves on 1 LDU bit grid" <|
            \_ ->
                grabbed partsOrPan
                    |> shiftDown
                    |> xIs 37
        , test "Shift held while dragging switches to 1 LDU bit grid" <|
            \_ ->
                grabbed partsOrPan
                    |> shiftDown
                    |> xIs 37
        , test "releasing Shift keeps the 20 LDU grid" <|
            \_ ->
                grabbed partsOrPan
                    |> shiftDown
                    |> shiftUp
                    |> xIs 40
        , test "the default mode moves on 1 LDU bit grid with Shift held" <|
            \_ ->
                grabbed Core.DragPartsOrOrbit
                    |> shiftDown
                    |> xIs 37
        , test "a Shift + press on a part grabs it" <|
            \_ ->
                let
                    pressed =
                        aimed partsOrPan
                            |> send (Viewport.MouseButtonDown 400 300 0 True False)
                in
                Expect.all
                    [ \m -> Expect.equal True (m.drag /= Nothing)
                    , \m -> Expect.equal False m.viewport.mousePanDragging
                    ]
                    pressed
        , test "a Shift + press on empty canvas pans" <|
            \_ ->
                let
                    before =
                        aimed partsOrPan

                    after =
                        before
                            |> send (Viewport.MouseButtonDown 10 10 0 True False)
                            |> send (Viewport.MouseMove 70 40)
                in
                Expect.all
                    [ \_ -> Expect.equal Nothing after.drag
                    , \_ -> Expect.notEqual before.viewport.camera.target after.viewport.camera.target
                    ]
                    ()
        , test "the default mode turns a Shift + press into a pan, not a grab" <|
            \_ ->
                aimed Core.DragPartsOrOrbit
                    |> send (Viewport.MouseButtonDown 400 300 0 True False)
                    |> .drag
                    |> Expect.equal Nothing
        , test "a Shift + click on a part toggles it in the selection" <|
            \_ ->
                let
                    base =
                        aimed partsOrPan

                    firstId =
                        Core.getPlacements base |> List.head |> Maybe.map .id |> Maybe.withDefault -1

                    clicked model =
                        model
                            |> send (Viewport.MouseButtonDown 400 300 0 True False)
                            |> send (Viewport.MouseUp 400 300)
                            |> .selection
                in
                Expect.all
                    [ \_ -> Expect.equal (Set.singleton firstId) (clicked { base | selection = Set.empty })
                    , \_ -> Expect.equal Set.empty (clicked base)
                    ]
                    ()
        , test "a Shift + press retains existing selection during press" <|
            \_ ->
                let
                    base =
                        aimed partsOrPan

                    firstId =
                        Core.getPlacements base |> List.head |> Maybe.map .id |> Maybe.withDefault -1

                    initialSel =
                        Set.singleton 99

                    withSel =
                        { base | selection = initialSel }

                    pressed =
                        withSel
                            |> send (Viewport.MouseButtonDown 400 300 0 True False)
                in
                Expect.all
                    [ \m -> Expect.equal initialSel m.selection
                    , \m -> Expect.equal (Just ( firstId, initialSel )) (m.drag |> Maybe.andThen .shiftToggle)
                    ]
                    pressed
        , test "Shift key held retains existing selection during press" <|
            \_ ->
                let
                    base =
                        aimed partsOrPan

                    firstId =
                        Core.getPlacements base |> List.head |> Maybe.map .id |> Maybe.withDefault -1

                    initialSel =
                        Set.singleton 99

                    withSel =
                        { base | selection = initialSel }

                    pressed =
                        withSel
                            |> shiftDown
                            |> send (Viewport.MouseButtonDown 400 300 0 False False)
                in
                Expect.all
                    [ \m -> Expect.equal initialSel m.selection
                    , \m -> Expect.equal (Just ( firstId, initialSel )) (m.drag |> Maybe.andThen .shiftToggle)
                    ]
                    pressed
        , test "setShiftHeld records the snap modifier and enables bit mode during drag" <|
            \_ ->
                grabbed partsOrPan
                    |> Core.setShiftHeld True
                    |> Expect.all
                        [ \m -> Expect.equal True (Core.shiftHeld m)
                        , \m -> Expect.equal False (Core.fineMove m)
                        , xIs 37
                        ]
        , test "when dragging a brick on touch, a second finger selects bit-drag mode" <|
            \_ ->
                let
                    base =
                        aimed (Core.DragPartsOrPan Core.OneFingerPans)
                            |> Core.setGridStep 20

                    targetScreen =
                        screenOf base (vec3 37 0 -52)

                    draggedWithSecondFinger =
                        base
                            |> send (Viewport.PointerTouchStart { id = 1, x = 400, y = 300 })
                            |> send (Viewport.PointerTouchStart { id = 2, x = 100, y = 100 })
                            |> send (Viewport.PointerTouchMove { id = 1, x = Tuple.first targetScreen, y = Tuple.second targetScreen })
                in
                Expect.all
                    [ \m -> Expect.equal True (Core.shiftHeld m)
                    , \m ->
                        case firstPosition m of
                            Just pos ->
                                Expect.within (Expect.Absolute 0.51) 37 (Vec3.getX pos)

                            Nothing ->
                                Expect.fail "the part vanished"
                    ]
                    draggedWithSecondFinger
        , test "fineMove (Bit step) disables magnetic snapping during drag" <|
            \_ ->
                let
                    base =
                        aimed partsOrPan
                            |> Core.setGridStep 20
                            |> Core.setFineMove True

                    targetScreen =
                        screenOf base (vec3 37 0 -52)

                    dragged =
                        base
                            |> send (Viewport.MouseButtonDown 400 300 0 False False)
                            |> send (Viewport.MouseMove (Tuple.first targetScreen) (Tuple.second targetScreen))
                in
                Expect.all
                    [ \m -> Expect.equal Nothing m.activeSnap
                    , \m ->
                        case firstPosition m of
                            Just pos ->
                                Expect.within (Expect.Absolute 0.51) 37 (Vec3.getX pos)

                            Nothing ->
                                Expect.fail "the part vanished"
                    ]
                    dragged
        ]


{-| New parts rest on the ground, and body drags rest parts on their support.
-}
restingSuite : Test
restingSuite =
    let
        added =
            loadedAt []
                |> Core.addPart "3001.dat" 14 (vec3 0 0 0)
                |> (\( m, _, _ ) -> m)

        pressCentre model =
            Core.update (Core.ViewportMsg (Viewport.MouseButtonDown 400 300 0 False False)) model
                |> (\( m, _, _ ) -> { m | altHeld = True })

        aimAt point model =
            let
                vp =
                    model.viewport

                cam =
                    vp.camera
            in
            { model | viewport = { vp | camera = { cam | target = Gizmo.toRender point } } }
                |> Core.setGizmoStyle Core.NoGizmo

        project model renderY point =
            Gizmo.project model.viewport.camera model.viewport.width model.viewport.height (Vec3.setY renderY point)
                |> Maybe.withDefault ( -1, -1 )
    in
    describe "resting on the ground and on supports"
        [ test "addPart puts a brick's bottom on the ground (origin Y = -24)" <|
            \_ -> firstPosition added |> Expect.equal (Just (vec3 0 -24 0))
        , test "addPart's Y is the height the bottom rests at" <|
            \_ ->
                added
                    |> Core.addPart "3001.dat" 14 (vec3 40 -24 0)
                    |> (\( m, _, _ ) -> Core.getPlacements m |> List.reverse |> List.head)
                    |> Maybe.map (\p -> Mat4.transform p.matrix (vec3 0 0 0))
                    |> Expect.equal (Just (vec3 40 -48 0))
        , test "addPartCentered puts the part under the camera target (render Z is −LDraw Z)" <|
            \_ ->
                let
                    model =
                        loadedAt []

                    vp =
                        model.viewport

                    cam =
                        vp.camera
                in
                { model | viewport = { vp | camera = { cam | target = vec3 40 0 100 } } }
                    |> Core.addPartCentered "3001.dat" 14
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map (\p -> ( Vec3.getX p, Vec3.getZ p ))
                    |> Expect.equal (Just ( 40, -100 ))
        , test "addPartCentered rests on the ground too" <|
            \_ ->
                loadedAt []
                    |> Core.addPartCentered "3001.dat" 14
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map Vec3.getY
                    |> Expect.equal (Just -24)
        , test "the first drag of a new brick does not move it vertically" <|
            \_ ->
                added
                    |> aimAt (vec3 0 -24 0)
                    |> pressCentre
                    |> moveTo ( 400, 300 )
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))
                    |> Expect.equal (Just -24)
        , test "with drag settling on, a floating brick settles onto its support on the first move (no remembered gap)" <|
            \_ ->
                grabbedAt [ vec3 0 -90 0, vec3 0 -24 0 ]
                    |> Core.setDragSettles True
                    |> moveTo ( 400, 300 )
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))
                    |> Expect.equal (Just -48)
        , test "with drag settling on, a stacked brick slid off its support drops to the ground" <|
            \_ ->
                let
                    model =
                        grabbedAt [ vec3 0 -48 0, vec3 0 -24 0 ]
                            |> Core.setDragSettles True
                in
                model
                    |> moveTo (project model 48 (vec3 100 0 0))
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))
                    |> Expect.equal (Just -24)
        , test "with drag settling off (default), a stacked brick slid off its support keeps its plane height" <|
            \_ ->
                let
                    model =
                        grabbedAt [ vec3 0 -48 0, vec3 0 -24 0 ]
                in
                model
                    |> moveTo (project model 48 (vec3 100 0 0))
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))
                    |> Expect.equal (Just -48)
        , test "dwelling over a stack raises the brick step-by-step to the top" <|
            \_ ->
                let
                    -- lead at 0, a two-brick column at x = 100
                    model =
                        grabbedAt [ vec3 0 -24 0, vec3 100 -24 0, vec3 100 -52 0 ]

                    -- Drag to x = 100 without dwell
                    ( moved, _, _ ) =
                        moveTo (screenOf model (vec3 100 0 0)) model

                    heightOf m =
                        firstPosition m |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))

                    -- Height before dwell: kept at ground level (-24)
                    heightBeforeDwell =
                        heightOf moved

                    -- Dwell 800ms: rises to first support level (-52)
                    ( ticked1, _, _ ) =
                        Core.update (Core.DragTick 800.0) moved

                    heightAfterStep1 =
                        heightOf ticked1

                    -- Dwell another 400ms: rises to top of stack (-76)
                    ( ticked2, _, _ ) =
                        Core.update (Core.DragTick 400.0) ticked1

                    heightAfterStep2 =
                        heightOf ticked2
                in
                Expect.all
                    [ \_ -> Expect.equal (Just -24) heightBeforeDwell
                    , \_ -> Expect.equal (Just -48) heightAfterStep1
                    , \_ -> Expect.equal (Just -76) heightAfterStep2
                    ]
                    ()
        , test "dwelling when pointing cursor directly at elevated brick top raises the brick to the stack top" <|
            \_ ->
                let
                    -- lead at 0, a two-brick column at x = 100 (top at -52)
                    model =
                        grabbedAt [ vec3 0 -24 0, vec3 100 -24 0, vec3 100 -52 0 ]

                    -- Aim directly at visual top of the elevated brick
                    ( moved, _, _ ) =
                        moveTo (screenOf model (vec3 100 -52 0)) model

                    heightOf m =
                        firstPosition m |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))

                    -- Dwell 550ms: climbs step 1
                    ( ticked1, _, _ ) =
                        Core.update (Core.DragTick 550.0) moved

                    -- Dwell another 350ms: climbs step 2 to top
                    ( ticked2, _, _ ) =
                        Core.update (Core.DragTick 350.0) ticked1
                in
                Expect.all
                    [ \_ -> Expect.equal (Just -48) (heightOf ticked1)
                    , \_ -> Expect.equal (Just -76) (heightOf ticked2)
                    ]
                    ()
        , test "dwelling over empty space lowers a stacked brick step-by-step to the floor" <|
            \_ ->
                let
                    -- lead at top of stack (Y = -76), column at x = 0
                    model =
                        grabbedAt [ vec3 0 -76 0, vec3 0 -24 0, vec3 0 -52 0 ]

                    -- Slide off the column to x = 100 (empty floor)
                    ( moved, _, _ ) =
                        moveTo (screenOf model (vec3 100 0 0)) model

                    heightOf m =
                        firstPosition m |> Maybe.map (\p -> toFloat (round (Vec3.getY p)))

                    heightBeforeDwell =
                        heightOf moved

                    -- Dwell 800ms: steps down by part height (24 LDU) to -52
                    ( ticked1, _, _ ) =
                        Core.update (Core.DragTick 800.0) moved

                    heightAfterStep1 =
                        heightOf ticked1

                    -- Dwell another 400ms: steps down by part height (24 LDU) to -28
                    ( ticked2, _, _ ) =
                        Core.update (Core.DragTick 400.0) ticked1

                    heightAfterStep2 =
                        heightOf ticked2

                    -- Dwell another 400ms: steps down to floor (-24)
                    ( ticked3, _, _ ) =
                        Core.update (Core.DragTick 400.0) ticked2

                    heightAfterStep3 =
                        heightOf ticked3
                in
                Expect.all
                    [ \_ -> Expect.equal (Just -76) heightBeforeDwell
                    , \_ -> Expect.equal (Just -52) heightAfterStep1
                    , \_ -> Expect.equal (Just -28) heightAfterStep2
                    , \_ -> Expect.equal (Just -24) heightAfterStep3
                    ]
                    ()
        , test "dwelling over a stack raises a group of bricks rigidly step-by-step to the top" <|
            \_ ->
                let
                    -- 2-brick group at x = 0 (lead) and x = 40; obstacle stack at x = 100
                    model =
                        grabbedGroupAt 2 [ vec3 0 -24 0, vec3 40 -24 0, vec3 100 -24 0, vec3 100 -52 0 ]

                    -- Drag group to x = 100 without dwell
                    ( moved, _, _ ) =
                        moveTo (screenOf model (vec3 100 0 0)) model

                    height1 m =
                        placementYAt 0 m

                    height2 m =
                        placementYAt 1 m

                    -- Before dwell: both kept at ground level (-24)
                    beforeDwell =
                        ( height1 moved, height2 moved )

                    -- Dwell 800ms: rises to first support level (-48)
                    ( ticked1, _, _ ) =
                        Core.update (Core.DragTick 800.0) moved

                    afterStep1 =
                        ( height1 ticked1, height2 ticked1 )

                    -- Dwell another 400ms: rises to top of stack (-76)
                    ( ticked2, _, _ ) =
                        Core.update (Core.DragTick 400.0) ticked1

                    afterStep2 =
                        ( height1 ticked2, height2 ticked2 )
                in
                Expect.all
                    [ \_ -> Expect.equal ( Just -24, Just -24 ) beforeDwell
                    , \_ -> Expect.equal ( Just -48, Just -48 ) afterStep1
                    , \_ -> Expect.equal ( Just -76, Just -76 ) afterStep2
                    ]
                    ()
        , test "dwelling over empty space lowers a stacked group of bricks step-by-step to the floor" <|
            \_ ->
                let
                    -- 2-brick group stacked at top (Y = -76), column at x = 0
                    model =
                        grabbedGroupAt 2 [ vec3 0 -76 0, vec3 40 -76 0, vec3 0 -24 0, vec3 0 -52 0 ]

                    -- Slide off the column to x = 100 (empty floor)
                    ( moved, _, _ ) =
                        moveTo (screenOf model (vec3 100 0 0)) model

                    height1 m =
                        placementYAt 0 m

                    height2 m =
                        placementYAt 1 m

                    beforeDwell =
                        ( height1 moved, height2 moved )

                    -- Dwell 800ms: steps down by part height (24 LDU) to -52
                    ( ticked1, _, _ ) =
                        Core.update (Core.DragTick 800.0) moved

                    afterStep1 =
                        ( height1 ticked1, height2 ticked1 )

                    -- Dwell another 400ms: steps down to -28
                    ( ticked2, _, _ ) =
                        Core.update (Core.DragTick 400.0) ticked1

                    afterStep2 =
                        ( height1 ticked2, height2 ticked2 )

                    -- Dwell another 400ms: steps down to floor (-24)
                    ( ticked3, _, _ ) =
                        Core.update (Core.DragTick 400.0) ticked2

                    afterStep3 =
                        ( height1 ticked3, height2 ticked3 )
                in
                Expect.all
                    [ \_ -> Expect.equal ( Just -76, Just -76 ) beforeDwell
                    , \_ -> Expect.equal ( Just -52, Just -52 ) afterStep1
                    , \_ -> Expect.equal ( Just -28, Just -28 ) afterStep2
                    , \_ -> Expect.equal ( Just -24, Just -24 ) afterStep3
                    ]
                    ()
        , test "dwelling over a stack viewed from below lowers a group of bricks to snap underneath" <|
            \_ ->
                let
                    baseModel =
                        grabbedGroupAt 2 [ vec3 0 -72 0, vec3 40 -72 0, vec3 100 -72 0, vec3 100 -48 0 ]

                    vp =
                        baseModel.viewport

                    cam =
                        vp.camera

                    -- Invert camera elevation to view from below
                    model =
                        { baseModel | viewport = { vp | camera = { cam | elevation = -0.5 } } }

                    ( moved, _, _ ) =
                        moveTo (project model 72 (vec3 100 0 0)) model

                    height1 m =
                        placementYAt 0 m

                    height2 m =
                        placementYAt 1 m

                    beforeDwell =
                        ( height1 moved, height2 moved )

                    -- Dwell 800ms: steps down towards underside (-48)
                    ( ticked1, _, _ ) =
                        Core.update (Core.DragTick 800.0) moved

                    afterStep1 =
                        ( height1 ticked1, height2 ticked1 )

                    -- Dwell another 400ms: steps down below the obstacle (-24)
                    ( ticked2, _, _ ) =
                        Core.update (Core.DragTick 400.0) ticked1

                    afterStep2 =
                        ( height1 ticked2, height2 ticked2 )
                in
                Expect.all
                    [ \_ -> Expect.equal ( Just -72, Just -72 ) beforeDwell
                    , \_ -> Expect.equal ( Just -48, Just -48 ) afterStep1
                    , \_ -> Expect.equal ( Just -24, Just -24 ) afterStep2
                    ]
                    ()
        ]


{-| Parts at `positions` (LDraw origins), a 1×1 `3005.dat` or any file the test
names, with the first one the lead of a body drag. Only 3001 has geometry here;
the others use their connectivity catalog box.
-}
loadedParts : List ( String, Vec3 ) -> Core.Model
loadedParts parts =
    let
        doc =
            List.foldl
                (\( file, pos ) d -> Document.addPlacement "" { part = file, color = 4, matrix = Mat4.makeTranslate pos } d |> Tuple.first)
                Document.empty
                parts

        ( model0, _ ) =
            Core.init
                { ldrawBase = "/ldraw"
                , ldrawFallbackBase = ""
                , defaultModelUrl = ""
                , initialHash = ""
                , supportsPointerEvents = True
                , document = Document.empty
                , gridStep = Just 20
                , rotateStep = Just 90
                , snapDistance = Just 24.0
                , collisionMode = Nothing
                }

        geometry =
            Parser.parseFile "4 16 -10 0 -10 10 0 -10 10 0 10 -10 0 10\n4 16 -10 24 -10 10 24 -10 10 24 10 -10 24 10"

        vp =
            model0.viewport

        ( loadedViewport, _, _ ) =
            Viewport.loadDocument doc { vp | partCache = Dict.insert "3001.dat" (Loaded geometry) vp.partCache }
    in
    { model0 | viewport = loadedViewport, document = doc }


{-| Whether `value` is on the stud lattice of a stud offset `offset` (a multiple of
20 from it, in LDU).
-}
onLattice : Float -> Float -> Bool
onLattice offset value =
    modBy 20 (round (value - offset)) == 0


selectAllPlacements : Core.Model -> Core.Model
selectAllPlacements model =
    { model | selection = Set.fromList (List.map .id (Core.getPlacements model)) }


latticeSuite : Test
latticeSuite =
    let
        -- A 1×1 (the lead, grabbed at its origin X 60) beside a 2×4 at the origin.
        pair =
            grabLead (vec3 60 -24 0) (loadedParts [ ( "3005.dat", vec3 60 -24 0 ), ( "3001.dat", vec3 0 -24 0 ) ])

        -- The render-space screen position of a point (render Y is up, Z is −LDraw Z).
        screenAt model point =
            Gizmo.project model.viewport.camera model.viewport.width model.viewport.height point
                |> Maybe.withDefault ( -1, -1 )

        leadXZ model =
            firstPosition model
                |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getZ p) ))

        -- The origin of the first placement with the given part file.
        originOf file model =
            Core.getPlacements model
                |> List.filter (\p -> p.part == file)
                |> List.head
                |> Maybe.map (\p -> Mat4.transform p.matrix (vec3 0 0 0))

        turnLeft model =
            Core.turnSelected StudioShortcuts.TurnLeft model |> (\( m, _, _ ) -> m)
    in
    describe "stud lattice (studs at 10 mod 20 for studded parts)"
        [ test "a 1×1 dragged over a 2×4 lands with X and Z on the lattice (10, 10)" <|
            \_ ->
                pair
                    |> moveTo (screenAt pair (vec3 3 24 -3))
                    |> (\( m, _, _ ) -> leadXZ m)
                    |> Expect.equal (Just ( 10, 10 ))
        , test "dragged to the other side of the 2×4, the 1×1 lands at Z = -10" <|
            \_ ->
                pair
                    |> moveTo (screenAt pair (vec3 3 24 3))
                    |> (\( m, _, _ ) -> leadXZ m)
                    |> Expect.equal (Just ( 10, -10 ))
        , test "a 1×2 turned 90° is re-snapped: its odd axis moves to X, its origin stays on the lattice" <|
            \_ ->
                loadedParts [ ( "3004.dat", vec3 0 -24 10 ) ]
                    |> selectAllPlacements
                    |> turnLeft
                    |> firstPosition
                    |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getY p), round (Vec3.getZ p) ))
                    |> Expect.equal (Just ( 10, -24, 20 ))
        , test "a 1×2 tile (anti-studs only) turned 90° is re-snapped like a brick" <|
            \_ ->
                loadedParts [ ( "3069b.dat", vec3 0 -8 10 ) ]
                    |> selectAllPlacements
                    |> turnLeft
                    |> firstPosition
                    |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getZ p) ))
                    |> Expect.equal (Just ( 10, 20 ))
        , test "a lone Technic brick 3700 turned 90° is re-snapped like a 1×2 brick" <|
            \_ ->
                loadedParts [ ( "3700.dat", vec3 0 -24 10 ) ]
                    |> selectAllPlacements
                    |> turnLeft
                    |> firstPosition
                    |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getZ p) ))
                    |> Expect.equal (Just ( 10, 20 ))
        , test "a Technic brick 3700 held by a pin outside the selection is not re-snapped" <|
            \_ ->
                -- The 3673 lies along X through the hole centre (0, -14, 10),
                -- which stays put when the brick turns about its own centre.
                loadedParts [ ( "3700.dat", vec3 0 -24 10 ), ( "3673.dat", vec3 0 -14 10 ) ]
                    |> (\m -> { m | selection = Set.singleton 0 })
                    |> turnLeft
                    |> firstPosition
                    |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getZ p) ))
                    |> Expect.equal (Just ( 0, 10 ))
        , test "a Technic brick 3700 turned together with its pin is re-snapped" <|
            \_ ->
                loadedParts [ ( "3700.dat", vec3 0 -24 10 ), ( "3673.dat", vec3 0 -14 10 ) ]
                    |> selectAllPlacements
                    |> turnLeft
                    |> firstPosition
                    |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getZ p) ))
                    |> Expect.equal (Just ( 10, 20 ))
        , test "a turn in fine mode is not re-snapped" <|
            \_ ->
                loadedParts [ ( "3004.dat", vec3 0 -24 10 ) ]
                    |> selectAllPlacements
                    |> Core.setFineMove True
                    |> turnLeft
                    |> firstPosition
                    |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getZ p) ))
                    |> Expect.equal (Just ( 0, 10 ))
        , test "the re-snap leaves a glued part where it is" <|
            \_ ->
                let
                    -- The 1×1 is glued; the 1×2 beside it is free and is the only part turned.
                    base =
                        loadedParts [ ( "3004.dat", vec3 0 -24 10 ), ( "3005.dat", vec3 60 -24 10 ) ]
                            |> Core.setGlueEditable True

                    gluedId =
                        Core.getPlacements base
                            |> List.filter (\p -> p.part == "3005.dat")
                            |> List.map .id
                            |> List.head
                            |> Maybe.withDefault -1

                    glued =
                        { base | selection = Set.singleton gluedId }
                            |> Core.setGlued True
                            |> (\( m, _, _ ) -> m)
                            |> selectAllPlacements
                            |> turnLeft
                in
                Expect.all
                    [ \m -> Expect.equal (Just (vec3 60 -24 10)) (originOf "3005.dat" m)
                    , \m -> Expect.equal (Just (vec3 10 -24 20)) (originOf "3004.dat" m)
                    ]
                    glued
        , test "a nudge keeps the parity of the part (its origin stays on the lattice)" <|
            \_ ->
                loadedParts [ ( "3005.dat", vec3 10 -24 10 ) ]
                    |> selectAllPlacements
                    |> Core.update (Core.NudgeSelection (StudioShortcuts.Nudge { direction = StudioShortcuts.Right, fine = False }))
                    |> (\( m, _, _ ) -> originOf "3005.dat" m)
                    |> Maybe.map (\p -> ( onLattice 10 (Vec3.getX p), onLattice 10 (Vec3.getZ p) ))
                    |> Expect.equal (Just ( True, True ))
        , test "a new 1×1 from freeSpotFor is on the lattice" <|
            \_ ->
                let
                    spot =
                        Core.freeSpotFor "3005.dat" (loadedParts [ ( "3001.dat", vec3 0 -24 0 ) ])
                in
                Expect.equal ( True, True ) ( onLattice 10 (Vec3.getX spot), onLattice 10 (Vec3.getZ spot) )
        , test "addPart puts a 1×1 on the lattice (X and Z snapped, Y kept)" <|
            \_ ->
                Core.addPart "3005.dat" 14 (vec3 3 0 -3) (loadedParts [])
                    |> (\( m, _, _ ) -> firstPosition m)
                    |> Maybe.map (\p -> ( Vec3.getX p, Vec3.getY p, Vec3.getZ p ))
                    |> Expect.equal (Just ( 10, -24, -10 ))
        , test "an arc turn is re-snapped to the lattice, as a keyboard turn is" <|
            \_ ->
                let
                    base =
                        loadedParts [ ( "3004.dat", vec3 0 -24 10 ) ]
                            |> selectAllPlacements
                            |> Core.setGizmoStyle Core.MoveAndRotateGizmo
                            |> Core.setTool RotateTool

                    arc =
                        Core.currentArcHandles base |> List.head

                    axis =
                        arc |> Maybe.andThen .axisKind |> Maybe.withDefault AxisY

                    -- The 1×2's origin, rounded so float noise from two turn paths does not matter.
                    roundedOrigin model =
                        originOf "3004.dat" model
                            |> Maybe.map (\p -> ( round (Vec3.getX p), round (Vec3.getY p), round (Vec3.getZ p) ))

                    -- Drag the first arc handle a quarter turn counter-clockwise on screen.
                    arcTurned =
                        arc
                            |> Maybe.andThen
                                (\handle ->
                                    case handle.screenPoints of
                                        ( sx, sy ) :: _ ->
                                            let
                                                ( cx, cy ) =
                                                    handle.screenCenter

                                                ( ex, ey ) =
                                                    ( cx + (sy - cy), cy - (sx - cx) )
                                            in
                                            base
                                                |> (\m -> Core.update (Core.ViewportMsg (Viewport.MouseButtonDown sx sy 0 False False)) m)
                                                |> (\( m, _, _ ) -> m)
                                                |> (\m -> Core.update (Core.ViewportMsg (Viewport.MouseMove ex ey)) m)
                                                |> (\( m, _, _ ) -> m)
                                                |> (\m -> Core.update (Core.ViewportMsg (Viewport.MouseUp ex ey)) m)
                                                |> (\( m, _, _ ) -> m)
                                                |> roundedOrigin
                                                |> Just

                                        [] ->
                                            Nothing
                                )

                    keyboardTurns =
                        [ 1, -1 ]
                            |> List.map
                                (\n ->
                                    Core.rotateSelection axis n base
                                        |> (\( m, _, _ ) -> roundedOrigin m)
                                )
                in
                Expect.equal True (List.member arcTurned (List.map Just keyboardTurns))
        ]


{-| Like `grabLead`, but with `altHeld = False` so magnetic snapping is active.
-}
grabLeadSnapping : Vec3 -> Core.Model -> Core.Model
grabLeadSnapping lead model =
    let
        firstId =
            Document.placements model.document |> List.head |> Maybe.map .id |> Maybe.withDefault 0
    in
    grabPlacementSnapping firstId lead model


grabPlacementSnapping : Int -> Vec3 -> Core.Model -> Core.Model
grabPlacementSnapping placementId lead model =
    let
        grab =
            Gizmo.toRender lead

        vp =
            model.viewport

        cam =
            vp.camera
    in
    { model
        | viewport = Viewport.captureDrag { vp | camera = { cam | target = grab }, mousePressed = True }
        , selection = Set.singleton placementId
        , altHeld = False
        , drag =
            Just
                { kind = PlaneDrag grab
                , plane = Nothing
                , ids = [ placementId ]
                , start = ( 400, 300 )
                , lastPoint = ( 400, 300 )
                , original = model.document
                , amount = 0
                , elevationOffset = 0
                , axisLock = Nothing
                , modeAnchor = ( 400, 300 )
                , baseElevation = 0
                , shiftToggle = Nothing
                , dwellTime = 0.0
                , lastDwellPoint = ( 400, 300 )
                , lastDwellStepTime = 0.0
                }
    }


{-| Magnetic snapping must never place regular bricks inside each other.
-}
magneticSnapCollisionSuite : Test
magneticSnapCollisionSuite =
    let
        screenAt model point =
            Gizmo.project model.viewport.camera model.viewport.width model.viewport.height point
                |> Maybe.withDefault ( -1, -1 )

        documentCollisions model =
            let
                resolveLines name =
                    case Dict.get name model.viewport.partCache of
                        Just (Loaded lines) ->
                            Just lines

                        _ ->
                            Nothing

                effectiveBoxOf placement =
                    let
                        pConn =
                            Connectivity.extractPartConnectivity placement.part resolveLines

                        rawBox =
                            List.head pConn.boundingBoxes
                                |> Maybe.withDefault { min = vec3 -10 -4 -10, max = vec3 10 24 10 }
                    in
                    Connectivity.effectiveEnvelope rawBox pConn.connections

                boxes =
                    Document.placements model.document
                        |> List.map (\p -> ( p.id, p.matrix, effectiveBoxOf p ))
            in
            Connectivity.checkCollisions 0.5 boxes boxes
    in
    describe "magnetic snapping collision avoidance during drags"
        [ test "a body drag of two grouped 3004 assemblies aligns all four stud pairs" <|
            \_ ->
                let
                    ( model, firstReference, secondReference ) =
                        stackedGroups

                    -- Probe points on the second group's exposed brick faces.
                    -- Keep only a projected point whose real viewport ray hits
                    -- that reference; this avoids assuming which side is
                    -- visible from the auto-fit camera.
                    visibleSurfacePoints =
                        [ vec3 -25 -48 30
                        , vec3 -15 -48 30
                        , vec3 -25 -48 50
                        , vec3 -15 -48 50
                        , vec3 -40 -36 30
                        , vec3 0 -36 30
                        , vec3 -40 -36 50
                        , vec3 0 -36 50
                        , vec3 -25 -36 20
                        , vec3 -15 -36 20
                        , vec3 -25 -36 40
                        , vec3 -15 -36 40
                        ]

                    projectedPick =
                        visibleSurfacePoints
                            |> List.filterMap
                                (\surfacePoint ->
                                    let
                                        screenPoint =
                                            screenAt model (Gizmo.toRender surfacePoint)
                                    in
                                    Viewport.pickBodyPoint (Tuple.first screenPoint) (Tuple.second screenPoint) model.viewport
                                        |> Maybe.map (Tuple.pair screenPoint)
                                )
                            |> List.filter (Tuple.second >> .source >> (==) secondReference)
                            |> List.head

                    pressPoint =
                        projectedPick |> Maybe.map Tuple.first |> Maybe.withDefault ( -1, -1 )

                    picked =
                        projectedPick |> Maybe.map Tuple.second

                    fixedPlane =
                        picked |> Maybe.map (\hit -> DragPlane.choose model.viewport.camera hit.point)

                    ( pressed, _, _ ) =
                        Core.update
                            (Core.ViewportMsg
                                (Viewport.MouseButtonDown (Tuple.first pressPoint) (Tuple.second pressPoint) 0 False False)
                            )
                            model

                    -- Move the upper group one stud in X. The bridge test
                    -- confirms that this lands all four anti-studs on the
                    -- corresponding target studs, not just one pair.
                    cursorEndpoint =
                        case picked of
                            Just hit ->
                                screenAt model (Vec3.add hit.point (vec3 20 0 0))

                            Nothing ->
                                ( -1, -1 )

                    ( moved, _, _ ) =
                        Core.update
                            (Core.ViewportMsg
                                (Viewport.MouseMove (Tuple.first cursorEndpoint) (Tuple.second cursorEndpoint))
                            )
                            pressed

                    ( dropped, _, _ ) =
                        Core.update
                            (Core.ViewportMsg
                                (Viewport.MouseUp (Tuple.first cursorEndpoint) (Tuple.second cursorEndpoint))
                            )
                            moved

                    secondPosition =
                        Document.getPlacement secondReference dropped.document
                            |> Maybe.map (\p -> Mat4.transform p.matrix (vec3 0 0 0))
                in
                Expect.all
                    [ \_ -> Expect.equal (Just secondReference) (Maybe.map .source picked)
                    , \_ -> Expect.equal (Just [ secondReference ]) (Maybe.map .ids pressed.drag)
                    , \_ -> Expect.equal fixedPlane (Maybe.andThen .plane pressed.drag)
                    , \_ -> Expect.equal (Just DragPlane.Horizontal) (Maybe.map .mode fixedPlane)
                    , \_ ->
                        case Maybe.map .kind pressed.drag of
                            Just (PlaneDrag _) ->
                                Expect.pass

                            _ ->
                                Expect.fail "the projected surface press did not start a body drag"
                    , \_ -> Expect.equal (Just firstReference) (Maybe.map .targetPlacementId moved.activeSnap)
                    , \_ -> Expect.equal Nothing dropped.drag
                    , \_ ->
                        case secondPosition of
                            Just position ->
                                Vec3.distance position (vec3 0 -48 40)
                                    |> Expect.within (Expect.Absolute 0.01) 0

                            Nothing ->
                                Expect.fail "the dragged group reference has no position"
                    ]
                    ()
        , test "with CollisionOff, grouped children do not create phantom snap targets; the group reference still snaps at its world position" <|
            \_ ->
                let
                    model =
                        groupedAt [ vec3 -80 -24 0, vec3 200 -48 0, vec3 220 -24 0 ]

                    vp =
                        model.viewport

                    connectedBrick =
                        Parser.parseFile
                            "1 16 0 0 0 1 0 0 0 1 0 0 0 1 stud.dat\n4 16 -10 0 -10 10 0 -10 10 0 10 -10 0 10\n4 16 -10 24 -10 10 24 -10 10 24 10 -10 24 10"

                    ( loadedViewport, _, _ ) =
                        Viewport.loadDocument model.document
                            { vp | partCache = Dict.insert "3001.dat" (Loaded connectedBrick) vp.partCache }

                    snapping =
                        { model | viewport = loadedViewport }
                            |> Core.setCollisionMode Connectivity.CollisionOff
                            |> grabLeadSnapping (vec3 -80 -24 0)

                    moved =
                        moveTo (screenAt snapping (vec3 0 24 0)) snapping
                            |> (\( m, _, _ ) -> m)

                    movedToGroup =
                        moveTo (screenAt snapping (vec3 220 24 0)) snapping
                            |> (\( m, _, _ ) -> m)

                    groupReferenceId =
                        Document.mainPlacements model.document
                            |> List.filter (.part >> (==) "assembly.ldr")
                            |> List.head
                            |> Maybe.map .id
                in
                Expect.all
                    [ \_ -> Expect.equal Nothing moved.activeSnap
                    , \_ -> Expect.equal groupReferenceId (Maybe.map .targetPlacementId movedToGroup.activeSnap)
                    ]
                    ()
        , test "dragging a 2x4 near a two-brick stack does not snap inside the stack" <|
            \_ ->
                let
                    -- Bottom brick 1 at (0, -24, 0), top brick 2 at (0, -48, 0). Dragged brick 3 at (60, -24, 0).
                    stackModel =
                        grabLeadSnapping (vec3 60 -24 0)
                            (loadedParts
                                [ ( "3001.dat", vec3 60 -24 0 )
                                , ( "3001.dat", vec3 0 -48 0 )
                                , ( "3001.dat", vec3 0 -24 0 )
                                ]
                            )
                            |> Core.setDragSettles True

                    -- Drag towards the stack at (10, -24, 0)
                    moved =
                        stackModel
                            |> moveTo (screenAt stackModel (vec3 10 24 0))
                            |> (\( m, _, _ ) -> m)
                in
                Expect.all
                    [ \m -> Expect.equal [] (documentCollisions m)
                    , \m -> Expect.equal False (List.member (Just (vec3 0 -48 0)) [ firstPosition m ])
                    ]
                    moved
        , test "dragging a 2x4 near a half-covered brick does not snap inside the covering brick" <|
            \_ ->
                let
                    -- Base brick 1 at (0, -24, 0), 1x2 brick 2 at (20, -48, 0) covering right 2 studs.
                    -- Dragged 2x4 brick 3 at (60, -24, 0).
                    halfCoveredModel =
                        grabLeadSnapping (vec3 60 -24 0)
                            (loadedParts
                                [ ( "3001.dat", vec3 60 -24 0 )
                                , ( "3004.dat", vec3 20 -48 0 )
                                , ( "3001.dat", vec3 0 -24 0 )
                                ]
                            )
                            |> Core.setDragSettles True

                    -- Drag over base brick towards (0, -48, 0)
                    moved =
                        halfCoveredModel
                            |> moveTo (screenAt halfCoveredModel (vec3 0 24 0))
                            |> (\( m, _, _ ) -> m)
                in
                Expect.equal [] (documentCollisions moved)
        , test "dragging a brick near an adjacent ground brick does not snap inside the neighbour" <|
            \_ ->
                let
                    -- Neighbour brick at (0, -24, 0). Dragged brick at (60, -24, 0).
                    adjacentModel =
                        grabLeadSnapping (vec3 60 -24 0)
                            (loadedParts
                                [ ( "3001.dat", vec3 60 -24 0 )
                                , ( "3001.dat", vec3 0 -24 0 )
                                ]
                            )

                    -- Drag towards neighbour at (20, -24, 0) where a full 2x4 would overlap
                    moved =
                        adjacentModel
                            |> moveTo (screenAt adjacentModel (vec3 20 24 0))
                            |> (\( m, _, _ ) -> m)
                in
                Expect.equal [] (documentCollisions moved)
        , test "dragging a 1x1 tile over a 1x1 brick snaps on top" <|
            \_ ->
                let
                    pair =
                        grabLeadSnapping (vec3 60 -8 0)
                            (loadedParts [ ( "3070b.dat", vec3 60 -8 0 ), ( "3005.dat", vec3 0 -24 0 ) ])
                            |> Core.setDragSettles True

                    moved =
                        pair
                            |> moveTo (screenAt pair (vec3 0 8 0))
                            |> (\( m, _, _ ) -> m)
                in
                Expect.equal (Just (vec3 0 -32 0)) (firstPosition moved)
        ]


{-| Tests for copy, paste, duplicate, text-entry guard, and disabled paste.
-}
copyPasteSuite : Test
copyPasteSuite =
    describe "Copy and Paste"
        [ test "copySelection stores selected part and pasteClipboard creates offset copy" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    copied =
                        Core.copySelection model1

                    ( pasted, _, _ ) =
                        Core.pasteClipboard copied

                    placements =
                        Core.getPlacements pasted

                    firstPos =
                        List.head placements |> Maybe.map (.matrix >> Transform.position)

                    secondPos =
                        List.drop 1 placements |> List.head |> Maybe.map (.matrix >> Transform.position)
                in
                Expect.all
                    [ \_ -> Expect.equal (Core.hasClipboard copied) True
                    , \_ -> Expect.equal (Core.clipboardCount copied) 1
                    , \_ -> Expect.equal (List.length placements) 2
                    , \_ -> Expect.equal (Core.selectionCount pasted) 1
                    , \_ ->
                        case ( firstPos, secondPos ) of
                            ( Just p1, Just p2 ) ->
                                Expect.within (Expect.Absolute 0.01) 20.0 (Vec3.getX p2 - Vec3.getX p1)

                            _ ->
                                Expect.fail "Expected two placements"
                    ]
                    ()
        , test "multi-part paste with sequential offsets" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( model2, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 100 0 0) model1

                    selectedBoth =
                        Core.selectAll model2

                    copied =
                        Core.copySelection selectedBoth

                    ( paste1, _, _ ) =
                        Core.pasteClipboard copied

                    ( paste2, _, _ ) =
                        Core.pasteClipboard paste1

                    p2Placements =
                        Core.getPlacements paste2
                in
                Expect.all
                    [ \_ -> Expect.equal (Core.clipboardCount copied) 2
                    , \_ -> Expect.equal (List.length (Core.getPlacements paste1)) 4
                    , \_ -> Expect.equal (List.length p2Placements) 6
                    , \_ -> Expect.equal (Core.selectionCount paste2) 2
                    ]
                    ()
        , test "single-step undo removes all pasted parts from a multi-part paste" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( model2, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 100 0 0) model1

                    selectedBoth =
                        Core.selectAll model2

                    copied =
                        Core.copySelection selectedBoth

                    ( pasted, _, _ ) =
                        Core.pasteClipboard copied

                    ( undone, _, _ ) =
                        Core.undo pasted
                in
                Expect.all
                    [ \_ -> Expect.equal (List.length (Core.getPlacements pasted)) 4
                    , \_ -> Expect.equal (List.length (Core.getPlacements undone)) 2
                    ]
                    ()
        , test "Ctrl C and Ctrl V are ignored when typing in an input" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    copyKey =
                        let
                            k =
                                pressOn "INPUT" "c"
                        in
                        { k | ctrl = True }

                    ( afterCopy, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed copyKey)) model1

                    pasteKey =
                        let
                            k =
                                pressOn "INPUT" "v"
                        in
                        { k | ctrl = True }

                    ( afterPaste, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed pasteKey)) afterCopy
                in
                Expect.all
                    [ \m -> Expect.equal (Core.hasClipboard m) False
                    , \m -> Expect.equal (List.length (Core.getPlacements m)) 1
                    ]
                    afterPaste
        , test "disabled paste prevents pasteClipboard and Ctrl V from adding parts" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    copied =
                        Core.copySelection model1

                    disabledModel =
                        Core.setPasteEnabled False copied

                    ( afterPaste, _, _ ) =
                        Core.pasteClipboard disabledModel

                    pasteKey =
                        let
                            k =
                                pressOn "CANVAS" "v"
                        in
                        { k | ctrl = True }

                    ( afterKeyPaste, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed pasteKey)) disabledModel
                in
                Expect.all
                    [ \_ -> Expect.equal (List.length (Core.getPlacements afterPaste)) 1
                    , \_ -> Expect.equal (List.length (Core.getPlacements afterKeyPaste)) 1
                    ]
                    ()
        , test "canvas shortcuts Ctrl C, Ctrl V, Ctrl D work on canvas" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    copyKey =
                        let
                            k =
                                pressOn "CANVAS" "c"
                        in
                        { k | ctrl = True }

                    pasteKey =
                        let
                            k =
                                pressOn "CANVAS" "v"
                        in
                        { k | ctrl = True }

                    dupKey =
                        let
                            k =
                                pressOn "CANVAS" "d"
                        in
                        { k | ctrl = True }

                    ( afterCopy, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed copyKey)) model1

                    ( afterPaste, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed pasteKey)) afterCopy

                    ( afterDup, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed dupKey)) afterPaste
                in
                Expect.all
                    [ \_ -> Expect.equal (Core.hasClipboard afterCopy) True
                    , \_ -> Expect.equal (List.length (Core.getPlacements afterPaste)) 2
                    , \_ -> Expect.equal (List.length (Core.getPlacements afterDup)) 3
                    ]
                    ()
        , test "cutSelection copies to clipboard, deletes selected part, and Ctrl+X shortcut works" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( model1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( afterCut, _, _ ) =
                        Core.cutSelection model1

                    ( afterPaste, _, _ ) =
                        Core.pasteClipboard afterCut

                    cutKey =
                        let
                            k =
                                pressOn "CANVAS" "x"
                        in
                        { k | ctrl = True }

                    ( afterKeyCut, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed cutKey)) model1
                in
                Expect.all
                    [ \_ -> Expect.equal (List.length (Core.getPlacements afterCut)) 0
                    , \_ -> Expect.equal (Core.hasClipboard afterCut) True
                    , \_ -> Expect.equal (List.length (Core.getPlacements afterPaste)) 1
                    , \_ -> Expect.equal (List.length (Core.getPlacements afterKeyCut)) 0
                    , \_ -> Expect.equal (Core.hasClipboard afterKeyCut) True
                    ]
                    ()
        , test "groupSelection and explodeSelection group multiple parts and unpack them" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( m1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( m2, _, _ ) =
                        Core.addPart "3001.dat" 4 (vec3 40 0 0) m1

                    bothSel =
                        Core.selectAll m2

                    canGroupBefore =
                        Core.canGroup bothSel

                    ( grouped, _, _ ) =
                        Core.groupSelection bothSel

                    canGroupAfter =
                        Core.canGroup grouped

                    canExplodeGrouped =
                        Core.canExplode grouped

                    ( exploded, _, _ ) =
                        Core.explodeSelection grouped
                in
                Expect.all
                    [ \_ -> Expect.equal True canGroupBefore
                    , \_ -> Expect.equal 1 (List.length (Document.mainPlacements grouped.document))
                    , \_ -> Expect.equal 1 (Set.size grouped.selection)
                    , \_ -> Expect.equal False canGroupAfter
                    , \_ -> Expect.equal True canExplodeGrouped
                    , \_ -> Expect.equal 2 (List.length (Document.mainPlacements exploded.document))
                    , \_ -> Expect.equal 2 (Set.size exploded.selection)
                    ]
                    ()
        , test "recolorSelection recolors all constituent parts of a selected group, supports undo/redo, and preserves color on explode" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( m1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( m2, _, _ ) =
                        Core.addPart "3001.dat" 4 (vec3 40 0 0) m1

                    ( grouped, _, _ ) =
                        Core.groupSelection (Core.selectAll m2)

                    ( recolored, _, _ ) =
                        Core.recolorSelection 1 grouped

                    ( undone, _, _ ) =
                        Core.undo recolored

                    ( redone, _, _ ) =
                        Core.redo undone

                    ( exploded, _, _ ) =
                        Core.explodeSelection redone
                in
                Expect.all
                    [ \_ -> Expect.equal [ 1, 1, 1 ] (List.map .color (Core.getPlacements recolored))
                    , \_ -> Expect.equal [ 16, 14, 4 ] (List.map .color (Core.getPlacements undone))
                    , \_ -> Expect.equal [ 1, 1, 1 ] (List.map .color (Core.getPlacements redone))
                    , \_ -> Expect.equal [ 1, 1 ] (List.map .color (Document.mainPlacements exploded.document))
                    ]
                    ()
        , test "recolorSelection does not recolor a group containing a glued part" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( m1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) (Core.setGlueEditable True model0)

                    ( m1Glued, _, _ ) =
                        Core.setGlued True m1

                    ( m2, _, _ ) =
                        Core.addPart "3001.dat" 4 (vec3 40 0 0) m1Glued

                    ( grouped, _, _ ) =
                        Core.groupSelection (Core.selectAll m2)

                    ( afterRecolor, _, _ ) =
                        Core.recolorSelection 1 grouped
                in
                Expect.equal [ 16, 14, 4 ] (List.map .color (Core.getPlacements afterRecolor))
        , test "group and explode keyboard shortcuts Ctrl+G and Ctrl+Shift+G work on canvas" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( m1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( m2, _, _ ) =
                        Core.addPart "3001.dat" 4 (vec3 40 0 0) m1

                    bothSel =
                        Core.selectAll m2

                    groupKey =
                        let
                            k =
                                pressOn "CANVAS" "g"
                        in
                        { k | ctrl = True }

                    ( afterGroupKey, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed groupKey)) bothSel

                    ungroupKey =
                        let
                            k =
                                pressOn "CANVAS" "G"
                        in
                        { k | ctrl = True, shift = True }

                    ( afterUngroupKey, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.KeyPressed ungroupKey)) afterGroupKey
                in
                Expect.all
                    [ \_ -> Expect.equal 1 (List.length (Document.mainPlacements afterGroupKey.document))
                    , \_ -> Expect.equal 2 (List.length (Document.mainPlacements afterUngroupKey.document))
                    ]
                    ()
        , test "Viewport.Tapped toggles selection when shiftHeld is true" <|
            \_ ->
                let
                    config =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model0, _ ) =
                        Core.init config

                    ( m1, _, _ ) =
                        Core.addPart "3001.dat" 14 (vec3 0 0 0) model0

                    ( m2, _, _ ) =
                        Core.addPart "3001.dat" 4 (vec3 40 0 0) m1

                    -- Without shift, tap on empty space clears selection
                    ( down1, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.PointerTouchStart { id = 1, x = -100, y = -100 })) m2

                    ( cleared, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.PointerTouchEnd 1)) down1

                    -- With shiftHeld, tap on empty space preserves selection
                    shifted =
                        Core.setShiftHeld True m2

                    ( down2, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.PointerTouchStart { id = 2, x = -100, y = -100 })) shifted

                    ( preserved, _, _ ) =
                        Core.update (Core.ViewportMsg (Viewport.PointerTouchEnd 2)) down2
                in
                Expect.all
                    [ \_ -> Expect.equal Set.empty cleared.selection
                    , \_ -> Expect.equal m2.selection preserved.selection
                    ]
                    ()
        , describe "recolorSelection"
            [ test "recolors a single selected part, emits DocumentChanged, and records undo" <|
                \_ ->
                    let
                        ( recolored, _, events ) =
                            Core.recolorSelection 4 addedPart
                    in
                    Expect.all
                        [ \m -> Expect.equal [ 4 ] (List.map .color (Core.getPlacements m))
                        , \m -> Expect.equal (Core.canUndo m) True
                        , \_ -> Expect.equal True (List.any isDocChanged events)
                        ]
                        recolored
            , test "recolors multiple selected parts" <|
                \_ ->
                    let
                        ( withTwo, _, _ ) =
                            Core.addPart "3004.dat" 1 (vec3 40 0 0) addedPart

                        withBothSelected =
                            Core.selectAll withTwo

                        ( recolored, _, _ ) =
                            Core.recolorSelection 4 withBothSelected
                    in
                    Expect.equal [ 4, 4 ] (List.map .color (Core.getPlacements recolored))
            , test "ignores glued parts when recoloring selection" <|
                \_ ->
                    let
                        ( gluedBase, _, _ ) =
                            Core.setGlued True addedPart

                        ( withTwo, _, _ ) =
                            Core.addPart "3004.dat" 1 (vec3 40 0 0) gluedBase

                        withBothSelected =
                            Core.selectAll withTwo

                        ( recolored, _, _ ) =
                            Core.recolorSelection 4 withBothSelected
                    in
                    Expect.equal [ 14, 4 ] (List.map .color (Core.getPlacements recolored))
            , test "does nothing and records no history if only glued parts are selected" <|
                \_ ->
                    let
                        ( gluedBase, _, _ ) =
                            Core.setGlued True addedPart

                        ( recolored, _, events ) =
                            Core.recolorSelection 4 gluedBase
                    in
                    Expect.all
                        [ \m -> Expect.equal [ 14 ] (List.map .color (Core.getPlacements m))
                        , \_ -> Expect.equal False (List.any isDocChanged events)
                        ]
                        recolored
            , test "is a no-op and records no history if color is already the same" <|
                \_ ->
                    let
                        ( sameColorModel, _, events ) =
                            Core.recolorSelection 14 addedPart
                    in
                    Expect.all
                        [ \m -> Expect.equal [ 14 ] (List.map .color (Core.getPlacements m))
                        , \_ -> Expect.equal False (List.any isDocChanged events)
                        ]
                        sameColorModel
            , test "supports undo and redo" <|
                \_ ->
                    let
                        ( recolored, _, _ ) =
                            Core.recolorSelection 4 addedPart

                        ( undone, _, _ ) =
                            Core.undo recolored

                        ( redone, _, _ ) =
                            Core.redo undone
                    in
                    Expect.all
                        [ \_ -> Expect.equal [ 4 ] (List.map .color (Core.getPlacements recolored))
                        , \_ -> Expect.equal [ 14 ] (List.map .color (Core.getPlacements undone))
                        , \_ -> Expect.equal [ 4 ] (List.map .color (Core.getPlacements redone))
                        ]
                        ()
            , test "does nothing during a drag" <|
                \_ ->
                    let
                        dragging =
                            draggingModel addedPart

                        ( recolored, _, events ) =
                            Core.recolorSelection 4 dragging
                    in
                    Expect.all
                        [ \m -> Expect.equal [ 14 ] (List.map .color (Core.getPlacements m))
                        , \_ -> Expect.equal False (List.any isDocChanged events)
                        ]
                        recolored
            ]
        ]


{-| The grouping lock: disabled with nothing selected, locked on one group, open
otherwise; pressing it unlocks a group or merges the selection into one group.
-}
groupLockSuite : Test
groupLockSuite =
    let
        -- Bricks 0 (loose), and 1 and 2 grouped into the reference with id 3.
        grouped =
            groupedAt [ vec3 0 -24 0, vec3 40 -24 0, vec3 80 -24 0 ]

        groupId =
            grouped.document.nextId - 1

        select ids model =
            { model | selection = Set.fromList ids }

        press model =
            let
                ( after, _, _ ) =
                    Core.update Core.ToggleGroupLock model
            in
            after

        mainParts model =
            Document.mainPlacements model.document

        references model =
            List.filter (\p -> Document.isSubmodelReference p model.document) (mainParts model)
    in
    describe "grouping lock"
        [ test "is disabled with no selection, and pressing it does nothing" <|
            \_ ->
                let
                    empty =
                        select [] grouped
                in
                Expect.all
                    [ \m -> Expect.equal Core.GroupLockDisabled (Core.groupLock m)
                    , \m -> Expect.equal empty.document (press m).document
                    , \m -> Expect.equal empty.history (press m).history
                    ]
                    empty
        , test "is locked when the selection is a group" <|
            \_ ->
                Expect.equal Core.GroupLockLocked (Core.groupLock (select [ groupId ] grouped))
        , test "is open when only single ungrouped bricks are selected" <|
            \_ ->
                Expect.equal
                    [ Core.GroupLockOpen, Core.GroupLockOpen ]
                    [ Core.groupLock (select [ 0 ] grouped)
                    , Core.groupLock (select [ 0, 1, 2 ] loadedBricks)
                    ]
        , test "is open when a group is selected with more bricks" <|
            \_ ->
                Expect.equal Core.GroupLockOpen (Core.groupLock (select [ 0, groupId ] grouped))
        , test "pressing a locked group releases its bricks as single bricks" <|
            \_ ->
                let
                    unlocked =
                        press (select [ groupId ] grouped)
                in
                Expect.all
                    [ \m -> Expect.equal 3 (List.length (mainParts m))
                    , \m -> Expect.equal [] (references m)
                    , \m -> Expect.equal [] (List.filter (\s -> s.name == "assembly.ldr") m.document.submodels)
                    , \m -> Expect.equal 2 (Set.size m.selection)
                    , \m -> Expect.equal Core.GroupLockOpen (Core.groupLock m)
                    , \m -> Expect.equal True (Core.canUndo m)
                    ]
                    unlocked
        , test "pressing open singles groups them, and the lock then shows locked" <|
            \_ ->
                let
                    locked =
                        press (select [ 0, 1, 2 ] loadedBricks)
                in
                Expect.all
                    [ \m -> Expect.equal 1 (List.length (mainParts m))
                    , \m -> Expect.equal 1 (List.length (references m))
                    , \m -> Expect.equal Core.GroupLockLocked (Core.groupLock m)
                    ]
                    locked
        , test "pressing a group plus more bricks merges them all into one flat group" <|
            \_ ->
                let
                    merged =
                        press (select [ 0, groupId ] grouped)

                    groupSubmodels m =
                        List.filter (\s -> s.name /= "" && Document.normalise s.name /= "main.ldr") m.document.submodels

                    leafCount m =
                        groupSubmodels m
                            |> List.concatMap .entries
                            |> List.filter
                                (\e ->
                                    case e of
                                        Document.PlacementEntry p ->
                                            not (Document.isSubmodelReference p m.document)

                                        Document.Raw _ ->
                                            False
                                )
                            |> List.length
                in
                Expect.all
                    [ \m -> Expect.equal 1 (List.length (mainParts m))
                    , \m -> Expect.equal 1 (List.length (references m))
                    , \m -> Expect.equal 1 (List.length (groupSubmodels m))
                    , \m -> Expect.equal 3 (leafCount m)
                    , \m -> Expect.equal (Set.fromList (List.map .id (references m))) m.selection
                    , \m -> Expect.equal Core.GroupLockLocked (Core.groupLock m)
                    ]
                    merged
        , test "a single loose brick shows open, and pressing it changes nothing" <|
            \_ ->
                let
                    single =
                        select [ 0 ] grouped
                in
                Expect.equal single.history (press single).history
        ]


embeddedBackdropSuite : Test
embeddedBackdropSuite =
    describe "in-world embedded builder hooks"
        [ test "initWithPartCache seeds loaded host parts and preserves camera/minSceneRadius" <|
            \_ ->
                let
                    hostCache =
                        Dict.fromList [ ( "host-brick.dat", Loaded [] ) ]

                    baseCfg =
                        { ldrawBase = "/ldraw"
                        , ldrawFallbackBase = ""
                        , defaultModelUrl = ""
                        , initialHash = ""
                        , supportsPointerEvents = True
                        , document = Document.empty
                        , gridStep = Just 20
                        , rotateStep = Just 90
                        , snapDistance = Just 24.0
                        , collisionMode = Nothing
                        }

                    ( model, _ ) =
                        Core.initWithPartCache hostCache baseCfg

                    configured =
                        model
                            |> Core.setMinSceneRadius 3000
                            |> Core.setCamera { defaultCam | azimuth = 0.5, distance = 420 }
                            |> Core.seedPartCache (Dict.fromList [ ( "extra-brick.dat", Loaded [] ) ])

                    defaultCam =
                        Camera.init
                in
                Expect.all
                    [ \m -> Expect.equal (Just (Loaded [])) (Dict.get "host-brick.dat" m.viewport.partCache)
                    , \m -> Expect.equal (Just (Loaded [])) (Dict.get "extra-brick.dat" m.viewport.partCache)
                    , \m -> Expect.atLeast 3000 m.viewport.camera.sceneRadius
                    , \m -> Expect.within (Expect.Absolute 1.0e-6) 0.5 m.viewport.camera.azimuth
                    ]
                    configured
        ]
