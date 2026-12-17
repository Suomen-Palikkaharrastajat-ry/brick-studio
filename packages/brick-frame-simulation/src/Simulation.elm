module Simulation exposing
    ( Analysis
    , Config
    , DrivenPart
    , Event(..)
    , Model
    , MotionCycle
    , Msg(..)
    , PlaybackState
    , analyse
    , drivenEntitiesFor
    , drivenPartsFor
    , entities
    , gearEntitiesFor
    , init
    , markUnavailable
    , motionCycle
    , needsAnimationFrame
    , pickGear
    , refreshLods
    , reset
    , rotatingGearIds
    , setMotorSpeed
    , setRequestedMotorIndex
    , setTime
    , snapshotTriangles
    , snapshotTrianglesFor
    , subscriptions
    , update
    )

{-| The gear simulation as a stateful component: detection, playback and motor.

It owns the gear graph and the meshes of everything that rotates, advances the
playback clock, and answers "which gear is under this pixel". Gear angles are a
pure function of the clock (`angle = ratio × speed × t`), so scrubbing needs no
integration state.

The simulation never touches the viewport. A host feeds it the model once the
viewport has loaded the parts:

    ( simulation, analysis ) =
        Simulation.analyse { lines = viewport.topLevelLines, cache = viewport.partCache } model

`analysis.staticLines` are the lines the viewport should bake into the static
scene (`Viewport.beginFlatten`) — everything that is not a gear or riding on one.
Each frame the host draws `Simulation.entities` next to the viewport's scene.

-}

import Array
import Browser.Events
import Dict exposing (Dict)
import Gear.Animate as Animate exposing (MotorState)
import Gear.Components as Components
import Gear.Detect as Detect
import Gear.Lod as Lod exposing (Lod)
import Gear.Physics as Physics
import Gear.Types exposing (GearGraph, GearId, GearInstance, GearSpec)
import LDraw.ColorData exposing (Finish(..))
import LDraw.Connectivity as Connectivity exposing (ConnectionType(..))
import LDraw.Resolve exposing (PartCache, PartStatus(..))
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4
import Math.Vector3 as Vec3
import Render.Camera as Camera exposing (Camera)
import Render.EdgeShader as EdgeShader exposing (EdgeVertex)
import Render.GuideShader as GuideShader
import Render.Pick as Pick
import Render.Shader as Shader
import Render.Snapshot as Snapshot
import Render.Style as Style
import Set exposing (Set)
import Simulation.Meshes as Meshes
    exposing
        ( ComponentMeshRender
        , ComponentRender
        , GearRender
        )
import Time
import WebGL
import WebGL.Settings.Blend as Blend
import WebGL.Settings.DepthTest as DepthTest



-- ── Model ─────────────────────────────────────────────────────────────────────


{-| Playback clock and the motor settings shown in the UI.
-}
type alias PlaybackState =
    { running : Bool
    , currentTime : Float
    , motorGearId : Maybe GearId
    , motorSpeedRadPerSec : Float
    }


{-| What `init` needs from the host.

`gearSpecs` lists the part files that count as gears. `lodCache` holds
simplified versions of those parts for the low-detail meshes used at a
distance. `requestedMotorIndex` picks which detected gear starts as the motor
(`Nothing` = the gear whose directed traversal reaches the largest rotating
set, with document order breaking ties).

-}
type alias Config =
    { gearSpecs : List GearSpec
    , lodCache : PartCache
    , maxRpm : Float
    , initialRpm : Float
    , requestedMotorIndex : Maybe Int
    }


{-| Simulation state. Hosts read fields to draw their panels but change them
only through `update`, `analyse` and `reset`.
-}
type alias Model =
    { gearSpecs : List GearSpec
    , lodCache : PartCache
    , gearGraph : Maybe GearGraph
    , gearMeshes : Dict GearId GearRender
    , gearLods : Dict GearId Lod
    , components : List Components.ComponentInstance
    , componentMeshes : List ComponentMeshRender
    , componentRenders : List ComponentRender
    , drivenParts : List DrivenPart
    , motor : MotorState
    , playback : PlaybackState
    , maxRpm : Float
    , gearAngles : Dict GearId Float
    , lastFrameTime : Maybe Time.Posix
    , simulationChecked : Bool
    , simulationAvailable : Bool
    , requestedMotorIndex : Maybe Int
    }


{-| Nothing loaded yet; the motor speed is the initial RPM clamped to `maxRpm`.
-}
init : Config -> Model
init config =
    let
        maxRpmValue =
            max 1 config.maxRpm

        initialMotorRpm =
            clamp -maxRpmValue maxRpmValue config.initialRpm

        defaultMotor =
            Animate.defaultMotor
    in
    { gearSpecs = config.gearSpecs
    , lodCache = config.lodCache
    , gearGraph = Nothing
    , gearMeshes = Dict.empty
    , gearLods = Dict.empty
    , components = []
    , componentMeshes = []
    , componentRenders = []
    , drivenParts = []
    , motor = { defaultMotor | speedRadPerSec = initialMotorRpm * 2 * pi / 60 }
    , playback =
        { running = False
        , currentTime = 0.0
        , motorGearId = Nothing
        , motorSpeedRadPerSec = initialMotorRpm * 2 * pi / 60
        }
    , maxRpm = maxRpmValue
    , gearAngles = Dict.empty
    , lastFrameTime = Nothing
    , simulationChecked = False
    , simulationAvailable = False
    , requestedMotorIndex =
        config.requestedMotorIndex
    }


{-| Forget everything derived from the previous model. Call on the viewport's
`LoadStarted`.
-}
reset : Model -> Model
reset model =
    { model
        | gearGraph = Nothing
        , gearMeshes = Dict.empty
        , gearLods = Dict.empty
        , components = []
        , componentMeshes = []
        , componentRenders = []
        , drivenParts = []
        , motor = Animate.defaultMotor
        , playback =
            { running = False
            , currentTime = 0.0
            , motorGearId = Nothing
            , motorSpeedRadPerSec = 1.0
            }
        , gearAngles = Dict.empty
        , lastFrameTime = Nothing
        , simulationChecked = False
        , simulationAvailable = False
    }


{-| The model took the viewport's large-model path, where gear detection is
skipped because it walks the fully expanded part tree.
-}
markUnavailable : Model -> Model
markUnavailable model =
    { model
        | gearGraph = Nothing
        , gearMeshes = Dict.empty
        , gearLods = Dict.empty
        , components = []
        , componentMeshes = []
        , componentRenders = []
        , drivenParts = []
        , gearAngles = Dict.empty
        , simulationChecked = True
        , simulationAvailable = False
    }



-- ── Analysis ──────────────────────────────────────────────────────────────────


{-| What analysing a model found.

`staticLines` go to the geometry worker; `fallbackLines` are what the viewport
flattens locally if the worker fails (only gears are left out there).

-}
type alias Analysis =
    { staticLines : List LDrawLine
    , fallbackLines : List LDrawLine
    , gearCount : Int
    }


{-| Detect gears, build the gear graph and the meshes of everything that turns,
and pick the starting motor gear.
-}
analyse : { lines : List LDrawLine, cache : PartCache } -> Model -> ( Model, Analysis )
analyse { lines, cache } model =
    let
        taggedLines =
            tagGluedLines lines
                |> expandSubmodelLines cache

        gearInstances =
            Detect.extractGears model.gearSpecs (List.map Tuple.first taggedLines) cache

        components =
            topLevelComponents taggedLines

        drivenAxles =
            Meshes.buildDrivenAxles cache components gearInstances

        initialCoaxialGearByLine =
            List.map
                (\( line, isGlued ) ->
                    if isGlued then
                        Nothing

                    else if isTopLevelGearRef model.gearSpecs line then
                        Nothing

                    else
                        Meshes.topLevelCoaxialGear cache drivenAxles line gearInstances
                )
                taggedLines

        coaxialGearByLine =
            expandCoaxialConnectivity cache model.gearSpecs taggedLines gearInstances drivenAxles initialCoaxialGearByLine

        nonGearTopLevelLines =
            List.map2 (\( line, isGlued ) coaxial -> ( line, isGlued, coaxial )) taggedLines coaxialGearByLine
                |> List.filter
                    (\( line, isGlued, coaxial ) ->
                        if isGlued then
                            True

                        else
                            let
                                isDrivenAxle =
                                    case line of
                                        SubFileRef ref ->
                                            List.any (\a -> a.transform == ref.transform && a.file == ref.file) drivenAxles

                                        _ ->
                                            False
                            in
                            not (isRotatingGearRef model.gearSpecs line)
                                && not isDrivenAxle
                                && coaxial
                                == Nothing
                    )
                |> List.map (\( line, _, _ ) -> line)

        coaxialPartData =
            List.map2 (\( line, isGlued ) coaxial -> ( line, isGlued, coaxial )) taggedLines coaxialGearByLine
                |> List.filterMap
                    (\( line, isGlued, coaxial ) ->
                        if isGlued then
                            Nothing

                        else
                            case ( line, coaxial ) of
                                ( SubFileRef ref, Just gearId ) ->
                                    let
                                        isDrivenAxle =
                                            List.any (\a -> a.transform == ref.transform && a.file == ref.file) drivenAxles
                                    in
                                    if not (isTopLevelGearRef model.gearSpecs line) && not isDrivenAxle then
                                        Just
                                            { file = ref.file
                                            , color = resolveRootColor ref.color
                                            , transform = ref.transform
                                            , drivingGearId = gearId
                                            }

                                    else
                                        Nothing

                                _ ->
                                    Nothing
                    )

        -- Axles driven by a gear and parts riding on them, with the file and
        -- placement a host needs to draw them turning and hide their static copy.
        -- Only parts whose mesh loaded are listed, as those are the ones drawn.
        drivenParts =
            (List.map
                (\axle -> { drivingGearId = axle.drivingGearId, file = axle.file, transform = axle.transform })
                drivenAxles
                ++ List.map
                    (\part -> { drivingGearId = part.drivingGearId, file = part.file, transform = part.transform })
                    coaxialPartData
            )
                |> List.filter (\part -> isLoaded cache part.file)

        gearMeshes =
            Meshes.buildGearMeshes model.lodCache cache gearInstances

        graph =
            Detect.buildGearGraph gearInstances

        defaultMotorGearId =
            Physics.defaultMotorGearId graph

        selectedMotorGearId =
            case model.requestedMotorIndex of
                Just idx ->
                    case gearInstances |> List.drop idx |> List.head of
                        Just gear ->
                            if gear.spec.motorCapable && gear.spec.rotates then
                                Just gear.id

                            else
                                defaultMotorGearId

                        Nothing ->
                            defaultMotorGearId

                Nothing ->
                    defaultMotorGearId

        playbackState =
            model.playback

        baseMotor =
            model.motor

        motor =
            { baseMotor
                | drivingGearId = selectedMotorGearId
                , running = False
            }

        startTime =
            max 0 model.playback.currentTime

        initAngles =
            Animate.gearAngles motor graph startTime
    in
    ( { model
        | gearGraph = Just graph
        , gearMeshes = gearMeshes
        , components = components
        , componentMeshes =
            Meshes.buildComponentMeshRenders cache components gearInstances
                ++ Meshes.buildCoaxialMeshRenders cache gearInstances coaxialPartData
        , componentRenders = Meshes.buildComponentRenders cache components gearInstances
        , drivenParts = drivenParts
        , motor = motor
        , playback =
            { playbackState
                | running = False
                , currentTime = startTime
                , motorGearId = selectedMotorGearId
                , motorSpeedRadPerSec = motor.speedRadPerSec
            }
        , gearAngles = initAngles
        , simulationChecked = True
        , simulationAvailable = selectedMotorGearId /= Nothing
      }
    , { staticLines = nonGearTopLevelLines
      , fallbackLines = List.filter (not << isRotatingGearRef model.gearSpecs) lines
      , gearCount = List.length gearInstances
      }
    )


isLoaded : PartCache -> String -> Bool
isLoaded cache file =
    case Dict.get file cache of
        Just (Loaded _) ->
            True

        _ ->
            False


isTopLevelGearRef : List GearSpec -> LDrawLine -> Bool
isTopLevelGearRef specs line =
    case line of
        SubFileRef ref ->
            List.any (\spec -> spec.partFile == ref.file) specs

        _ ->
            False


isRotatingGearRef : List GearSpec -> LDrawLine -> Bool
isRotatingGearRef specs line =
    case line of
        SubFileRef ref ->
            List.any (\spec -> spec.partFile == ref.file && spec.rotates) specs

        _ ->
            False


isTopLevelAxleRef : LDrawLine -> Bool
isTopLevelAxleRef line =
    case line of
        SubFileRef ref ->
            List.any (\spec -> spec.partFile == ref.file && spec.kind == Components.AxleLike) Components.defaultSpecs

        _ ->
            False


isGlueLine : LDrawLine -> Bool
isGlueLine line =
    case line of
        Comment text ->
            let
                trimmed =
                    String.trim text
            in
            trimmed == "!PALIKKA GLUED" || trimmed == "0 !PALIKKA GLUED" || String.contains "!PALIKKA GLUED" trimmed

        _ ->
            False


tagGluedLines : List LDrawLine -> List ( LDrawLine, Bool )
tagGluedLines inputLines =
    let
        step line ( pendingGlue, acc ) =
            if isGlueLine line then
                ( True, ( line, False ) :: acc )

            else
                case line of
                    SubFileRef _ ->
                        ( False, ( line, pendingGlue ) :: acc )

                    _ ->
                        ( False, ( line, False ) :: acc )
    in
    List.foldl step ( False, [] ) inputLines
        |> Tuple.second
        |> List.reverse


type alias LineItem =
    { index : Int
    , line : LDrawLine
    , isGlued : Bool
    , points : List Connectivity.WorldConnectionPoint
    , isGearOrAxle : Bool
    , initialDrivingGearId : Maybe GearId
    }


type alias RotatingElement =
    { points : List Connectivity.WorldConnectionPoint
    , drivingGearId : GearId
    }


type alias Candidate =
    { index : Int
    , points : List Connectivity.WorldConnectionPoint
    }


expandCoaxialConnectivity :
    PartCache
    -> List GearSpec
    -> List ( LDrawLine, Bool )
    -> List GearInstance
    -> List Meshes.DrivenAxle
    -> List (Maybe GearId)
    -> List (Maybe GearId)
expandCoaxialConnectivity cache gearSpecs taggedLines gearInstances drivenAxles initialCoaxialGearByLine =
    let
        lineItems : List LineItem
        lineItems =
            List.map2
                (\( index, ( line, isGlued ) ) initialGearId ->
                    let
                        ( isGearOrAxle, points ) =
                            case line of
                                SubFileRef ref ->
                                    let
                                        isGa =
                                            isTopLevelGearRef gearSpecs line || isTopLevelAxleRef line

                                        pts =
                                            getPartWorldConnections cache ref.file ref.transform
                                    in
                                    ( isGa, pts )

                                _ ->
                                    ( False, [] )
                    in
                    { index = index
                    , line = line
                    , isGlued = isGlued
                    , points = points
                    , isGearOrAxle = isGearOrAxle
                    , initialDrivingGearId =
                        if isGlued then
                            Nothing

                        else
                            initialGearId
                    }
                )
                (List.indexedMap Tuple.pair taggedLines)
                initialCoaxialGearByLine

        initiallyGluedIndices =
            lineItems
                |> List.filter .isGlued
                |> List.map .index
                |> Set.fromList

        allAnchoredIndices =
            expandStaticAnchors lineItems initiallyGluedIndices

        gearElements : List RotatingElement
        gearElements =
            gearInstances
                |> List.map
                    (\gear ->
                        { points = getPartWorldConnections cache gear.spec.partFile gear.worldMatrix
                        , drivingGearId = gear.id
                        }
                    )

        axleElements : List RotatingElement
        axleElements =
            drivenAxles
                |> List.map
                    (\axle ->
                        { points = getPartWorldConnections cache axle.file axle.transform
                        , drivingGearId = axle.drivingGearId
                        }
                    )

        initialCoaxialElements : List RotatingElement
        initialCoaxialElements =
            lineItems
                |> List.filterMap
                    (\it ->
                        case it.initialDrivingGearId of
                            Just gid ->
                                if not (Set.member it.index allAnchoredIndices) then
                                    Just { points = it.points, drivingGearId = gid }

                                else
                                    Nothing

                            Nothing ->
                                Nothing
                    )

        initialRotating : List RotatingElement
        initialRotating =
            gearElements ++ axleElements ++ initialCoaxialElements

        candidates : List Candidate
        candidates =
            lineItems
                |> List.filterMap
                    (\it ->
                        if not it.isGlued && not (isTopLevelGearRef gearSpecs it.line) && not (Set.member it.index allAnchoredIndices) && (it.initialDrivingGearId == Nothing) && not (List.isEmpty it.points) then
                            Just { index = it.index, points = it.points }

                        else
                            Nothing
                    )

        ( _, assigned ) =
            expandRotating initialRotating candidates Dict.empty
    in
    lineItems
        |> List.map
            (\it ->
                if Set.member it.index allAnchoredIndices then
                    Nothing

                else
                    case Dict.get it.index assigned of
                        Just gid ->
                            Just gid

                        Nothing ->
                            it.initialDrivingGearId
            )


getPartWorldConnections : PartCache -> String -> Mat4.Mat4 -> List Connectivity.WorldConnectionPoint
getPartWorldConnections cache file transform =
    let
        conn =
            Connectivity.extractPartConnectivity file (Meshes.lookupPartLines cache)
    in
    List.map (Connectivity.transformPoint transform 0) conn.connections


expandStaticAnchors : List LineItem -> Set Int -> Set Int
expandStaticAnchors items anchored =
    let
        anchoredPoints =
            items
                |> List.filter (\it -> Set.member it.index anchored)
                |> List.concatMap .points

        newlyAnchored =
            items
                |> List.filter
                    (\it ->
                        not (Set.member it.index anchored)
                            && not it.isGearOrAxle
                            && partsAreStudConnected it.points anchoredPoints
                    )
                |> List.map .index
    in
    if List.isEmpty newlyAnchored then
        anchored

    else
        expandStaticAnchors items (List.foldl Set.insert anchored newlyAnchored)


expandRotating :
    List RotatingElement
    -> List Candidate
    -> Dict Int GearId
    -> ( List RotatingElement, Dict Int GearId )
expandRotating rotating candidates assigned =
    let
        findMatches candidate =
            rotating
                |> List.filterMap
                    (\rot ->
                        if partsAreRigidlyConnected candidate.points rot.points then
                            Just rot.drivingGearId

                        else
                            Nothing
                    )

        step candidate ( newlyAssigned, remainingCandidates ) =
            let
                matchedGearIds =
                    findMatches candidate
            in
            case matchedGearIds of
                [] ->
                    ( newlyAssigned, candidate :: remainingCandidates )

                firstGid :: restGids ->
                    if List.all (\gid -> gid == firstGid) restGids then
                        ( ( candidate.index, { points = candidate.points, drivingGearId = firstGid } )
                            :: newlyAssigned
                        , remainingCandidates
                        )

                    else
                        ( newlyAssigned, candidate :: remainingCandidates )

        ( newAssignments, nextCandidates ) =
            List.foldl step ( [], [] ) candidates
    in
    if List.isEmpty newAssignments then
        ( rotating, assigned )

    else
        let
            updatedAssigned =
                List.foldl (\( idx, rot ) acc -> Dict.insert idx rot.drivingGearId acc) assigned newAssignments

            newRotatingElements =
                List.map Tuple.second newAssignments
        in
        expandRotating (newRotatingElements ++ rotating) nextCandidates updatedAssigned


partsAreRigidlyConnected : List Connectivity.WorldConnectionPoint -> List Connectivity.WorldConnectionPoint -> Bool
partsAreRigidlyConnected ptsA ptsB =
    if List.isEmpty ptsA || List.isEmpty ptsB then
        False

    else
        List.any (\ptA -> List.any (\ptB -> arePointsRigidlyConnected ptA ptB) ptsB) ptsA


partsAreStudConnected : List Connectivity.WorldConnectionPoint -> List Connectivity.WorldConnectionPoint -> Bool
partsAreStudConnected ptsA ptsB =
    if List.isEmpty ptsA || List.isEmpty ptsB then
        False

    else
        List.any (\ptA -> List.any (\ptB -> arePointsStudConnected ptA ptB) ptsB) ptsA


{-| Whether two mated connection points hold their parts together so that they
turn as one: studs in anti-studs, a friction pin in a pin hole, an axle in an
axle hole (each within 1 LDU of the other's axis and along its length), a clip
or bar hole on a bar, a tyre on a rim, and mated rotational pairs (rigid at the
current angle). Not rigid, on purpose: an axle in a round pin hole and a
frictionless pin in a pin hole (they spin freely), and anything else.
-}
arePointsRigidlyConnected : Connectivity.WorldConnectionPoint -> Connectivity.WorldConnectionPoint -> Bool
arePointsRigidlyConnected ptA ptB =
    case ( ptA.connType, ptB.connType ) of
        ( Stud, AntiStud ) ->
            Vec3.distance ptA.worldPosition ptB.worldPosition
                <= 1.0
                && Vec3.dot ptA.worldNormal ptB.worldNormal
                < -0.7

        ( AntiStud, Stud ) ->
            Vec3.distance ptA.worldPosition ptB.worldPosition
                <= 1.0
                && Vec3.dot ptA.worldNormal ptB.worldNormal
                < -0.7

        ( TechnicPinMale male, TechnicPinFemale _ ) ->
            if male.friction then
                let
                    offset =
                        Vec3.sub ptB.worldPosition ptA.worldPosition

                    along =
                        Vec3.dot offset ptA.worldNormal

                    distToAxis =
                        Vec3.length (Vec3.sub offset (Vec3.scale along ptA.worldNormal))
                in
                distToAxis
                    <= 1.0
                    && along
                    >= -1.0
                    && along
                    <= male.length
                    + 1.0
                    && abs (Vec3.dot ptA.worldNormal ptB.worldNormal)
                    > 0.7

            else
                False

        ( TechnicPinFemale _, TechnicPinMale male ) ->
            if male.friction then
                let
                    offset =
                        Vec3.sub ptA.worldPosition ptB.worldPosition

                    along =
                        Vec3.dot offset ptB.worldNormal

                    distToAxis =
                        Vec3.length (Vec3.sub offset (Vec3.scale along ptB.worldNormal))
                in
                distToAxis
                    <= 1.0
                    && along
                    >= -1.0
                    && along
                    <= male.length
                    + 1.0
                    && abs (Vec3.dot ptA.worldNormal ptB.worldNormal)
                    > 0.7

            else
                False

        ( TechnicAxleMale male, TechnicAxleFemale _ ) ->
            let
                offset =
                    Vec3.sub ptB.worldPosition ptA.worldPosition

                along =
                    Vec3.dot offset ptA.worldNormal

                distToAxis =
                    Vec3.length (Vec3.sub offset (Vec3.scale along ptA.worldNormal))
            in
            distToAxis
                <= 1.0
                && along
                >= -1.0
                && along
                <= male.length
                + 1.0
                && abs (Vec3.dot ptA.worldNormal ptB.worldNormal)
                > 0.7

        ( TechnicAxleFemale _, TechnicAxleMale male ) ->
            let
                offset =
                    Vec3.sub ptA.worldPosition ptB.worldPosition

                along =
                    Vec3.dot offset ptB.worldNormal

                distToAxis =
                    Vec3.length (Vec3.sub offset (Vec3.scale along ptB.worldNormal))
            in
            distToAxis
                <= 1.0
                && along
                >= -1.0
                && along
                <= male.length
                + 1.0
                && abs (Vec3.dot ptA.worldNormal ptB.worldNormal)
                > 0.7

        ( ClipMale _, BarFemale _ ) ->
            Vec3.distance ptA.worldPosition ptB.worldPosition <= 1.0

        ( BarFemale _, ClipMale _ ) ->
            Vec3.distance ptA.worldPosition ptB.worldPosition <= 1.0

        ( BarFemale _, Connectivity.BarHole _ ) ->
            Vec3.distance ptA.worldPosition ptB.worldPosition <= 1.0

        ( Connectivity.BarHole _, BarFemale _ ) ->
            Vec3.distance ptA.worldPosition ptB.worldPosition <= 1.0

        ( Connectivity.WheelRim r, Connectivity.WheelTire t ) ->
            abs (r.diameter - t.diameter)
                <= 2.5
                && Vec3.distance ptA.worldPosition ptB.worldPosition
                <= 1.0
                && abs (Vec3.dot ptA.worldNormal ptB.worldNormal)
                > 0.7

        ( Connectivity.WheelTire t, Connectivity.WheelRim r ) ->
            abs (r.diameter - t.diameter)
                <= 2.5
                && Vec3.distance ptA.worldPosition ptB.worldPosition
                <= 1.0
                && abs (Vec3.dot ptA.worldNormal ptB.worldNormal)
                > 0.7

        _ ->
            -- Mated hinge, turntable and ball halves hold their parts together: the
            -- simulation treats them as rigid at their current angle (only gear
            -- trains move; posing a joint is the studio's job, see Gear.Joint).
            Connectivity.rotationalJoint ptA ptB /= Nothing


arePointsStudConnected : Connectivity.WorldConnectionPoint -> Connectivity.WorldConnectionPoint -> Bool
arePointsStudConnected ptA ptB =
    case ( ptA.connType, ptB.connType ) of
        ( Stud, AntiStud ) ->
            Vec3.distance ptA.worldPosition ptB.worldPosition
                <= 1.0
                && Vec3.dot ptA.worldNormal ptB.worldNormal
                < -0.7

        ( AntiStud, Stud ) ->
            Vec3.distance ptA.worldPosition ptB.worldPosition
                <= 1.0
                && Vec3.dot ptA.worldNormal ptB.worldNormal
                < -0.7

        _ ->
            False


topLevelComponents : List ( LDrawLine, Bool ) -> List Components.ComponentInstance
topLevelComponents taggedLines =
    taggedLines
        |> List.filterMap
            (\( line, isGlued ) ->
                if isGlued then
                    Nothing

                else
                    case line of
                        SubFileRef ref ->
                            case List.filter (\spec -> spec.partFile == ref.file) Components.defaultSpecs |> List.head of
                                Just spec ->
                                    let
                                        origin =
                                            Mat4.transform ref.transform (Vec3.vec3 0 0 0)

                                        axisEnd =
                                            Mat4.transform ref.transform (Vec3.vec3 0 0 1)

                                        rawAxis =
                                            Vec3.sub axisEnd origin

                                        axisLen =
                                            Vec3.length rawAxis

                                        axis =
                                            if axisLen < 1.0e-6 then
                                                Vec3.vec3 0 0 1

                                            else
                                                Vec3.scale (1 / axisLen) rawAxis
                                    in
                                    Just
                                        { kind = spec.kind
                                        , partFile = spec.partFile
                                        , color = resolveRootColor ref.color
                                        , worldPosition = origin
                                        , worldAxis = axis
                                        , worldMatrix = ref.transform
                                        }

                                Nothing ->
                                    Nothing

                        _ ->
                            Nothing
            )


resolveRootColor : Int -> Int
resolveRootColor colorCode =
    if colorCode == 16 || colorCode == -1 then
        15

    else
        colorCode


expandSubmodelLines : PartCache -> List ( LDrawLine, Bool ) -> List ( LDrawLine, Bool )
expandSubmodelLines cache taggedLines =
    let
        expandOne ( line, isGlued ) acc =
            case line of
                SubFileRef ref ->
                    let
                        lower =
                            String.toLower ref.file
                    in
                    if String.endsWith ".ldr" lower || String.endsWith ".mpd" lower || not (String.endsWith ".dat" lower) then
                        case Dict.get ref.file cache of
                            Just (Loaded subLines) ->
                                let
                                    expandedChild child =
                                        case child of
                                            SubFileRef childRef ->
                                                let
                                                    childColor =
                                                        if childRef.color == 16 || childRef.color == -1 then
                                                            ref.color

                                                        else
                                                            childRef.color
                                                in
                                                ( SubFileRef
                                                    { childRef
                                                        | transform = Mat4.mul ref.transform childRef.transform
                                                        , color = childColor
                                                    }
                                                , isGlued
                                                )

                                            other ->
                                                ( other, isGlued )

                                    childTagged =
                                        List.map expandedChild subLines
                                in
                                expandSubmodelLines cache childTagged ++ acc

                            _ ->
                                ( line, isGlued ) :: acc

                    else
                        ( line, isGlued ) :: acc

                _ ->
                    ( line, isGlued ) :: acc
    in
    List.foldl expandOne [] taggedLines
        |> List.reverse



-- ── Update ────────────────────────────────────────────────────────────────────


{-| Playback and motor controls. `Tick` is the animation frame.
-}
type Msg
    = Tick Time.Posix
    | Play
    | Pause
    | Stop
    | ToggleMotor
    | SetMotorGear GearId
    | SetMotorSpeed Float


{-| What the host may want to report. The payload is the playback time in seconds.
-}
type Event
    = PlayStateChanged Bool Float


{-| Advance the simulation, returning events for the host to report.
-}
update : Msg -> Model -> ( Model, List Event )
update msg model =
    case msg of
        Tick now ->
            if model.playback.running then
                let
                    dtSeconds =
                        case model.lastFrameTime of
                            Just prev ->
                                toFloat (Time.posixToMillis now - Time.posixToMillis prev) / 1000.0

                            Nothing ->
                                0.0

                    newTime =
                        model.playback.currentTime + dtSeconds

                    newAngles =
                        case model.gearGraph of
                            Just graph ->
                                Animate.gearAngles model.motor graph newTime

                            Nothing ->
                                Dict.empty

                    playbackState =
                        model.playback
                in
                ( { model
                    | playback = { playbackState | currentTime = newTime }
                    , gearAngles = newAngles
                    , lastFrameTime = Just now
                  }
                , []
                )

            else
                ( { model | lastFrameTime = Nothing }, [] )

        Play ->
            let
                playbackState =
                    model.playback

                motorState =
                    model.motor

                resolvedMotorGearId =
                    resolveMotorGearId model

                newMotor =
                    { motorState
                        | running = True
                        , drivingGearId = resolvedMotorGearId
                    }

                newAngles =
                    case model.gearGraph of
                        Just graph ->
                            Animate.gearAngles newMotor graph model.playback.currentTime

                        Nothing ->
                            Dict.empty
            in
            ( { model
                | playback =
                    { playbackState
                        | running = True
                        , motorGearId = resolvedMotorGearId
                    }
                , motor = newMotor
                , gearAngles = newAngles
                , lastFrameTime = Nothing
              }
            , [ PlayStateChanged True model.playback.currentTime ]
            )

        Pause ->
            let
                playbackState =
                    model.playback

                motorState =
                    model.motor
            in
            ( { model
                | playback = { playbackState | running = False }
                , motor = { motorState | running = False }
              }
            , [ PlayStateChanged False model.playback.currentTime ]
            )

        Stop ->
            let
                playbackState =
                    model.playback

                motorState =
                    model.motor

                resetAngles =
                    case model.gearGraph of
                        Just graph ->
                            Animate.gearAngles model.motor graph 0.0

                        Nothing ->
                            Dict.empty
            in
            ( { model
                | playback = { playbackState | running = False, currentTime = 0.0 }
                , motor = { motorState | running = False }
                , gearAngles = resetAngles
                , lastFrameTime = Nothing
              }
            , [ PlayStateChanged False 0.0 ]
            )

        ToggleMotor ->
            if model.playback.running then
                update Pause model

            else
                update Play model

        SetMotorGear id ->
            ( setMotorGear id model, [] )

        SetMotorSpeed rpm ->
            let
                motor =
                    model.motor

                playbackState =
                    model.playback

                clampedRpm =
                    clamp -model.maxRpm model.maxRpm rpm

                newMotor =
                    { motor | speedRadPerSec = clampedRpm * 2 * pi / 60 }
            in
            ( { model
                | motor = newMotor
                , playback = { playbackState | motorSpeedRadPerSec = newMotor.speedRadPerSec }
              }
            , []
            )


{-| Whether the playback clock needs animation frames.
-}
needsAnimationFrame : Model -> Bool
needsAnimationFrame model =
    model.playback.running


{-| Animation frames while playing, nothing otherwise.
-}
subscriptions : Model -> Sub Msg
subscriptions model =
    if needsAnimationFrame model then
        Browser.Events.onAnimationFrame Tick

    else
        Sub.none


resolveMotorGearId : Model -> Maybe GearId
resolveMotorGearId model =
    case model.motor.drivingGearId of
        Just gearId ->
            Just gearId

        Nothing ->
            case model.playback.motorGearId of
                Just gearId ->
                    Just gearId

                Nothing ->
                    case model.gearGraph of
                        Just graph ->
                            Physics.defaultMotorGearId graph

                        Nothing ->
                            Nothing


{-| Put the playback clock at `seconds` and recompute every gear angle from it,
for a host that runs its own clock instead of `Tick` (Brick Play in Technic mode).
Pure in the time: `setTime t` gives the same angles however it is reached.
-}
setTime : Float -> Model -> Model
setTime seconds model =
    let
        playbackState =
            model.playback
    in
    { model
        | playback = { playbackState | currentTime = seconds }
        , gearAngles =
            case model.gearGraph of
                Just graph ->
                    Animate.gearAngles model.motor graph seconds

                Nothing ->
                    Dict.empty
    }


{-| The gears that turn with the motor and have a mesh to draw them with — the
gears `gearEntitiesFor` can animate. Gears outside the motor's gear train, or
whose part has not loaded, are left out.
-}
rotatingGearIds : Model -> Set GearId
rotatingGearIds model =
    Dict.keys model.gearAngles
        |> List.filter (\gid -> Dict.member gid model.gearMeshes)
        |> Set.fromList


{-| How the animated gears repeat as the motor turns, independent of its speed.

  - `motorTurns` — the smallest number of motor turns after which every
    animated gear (and so every part turning with one) is back where it
    started, or `Nothing` when that cycle is too long to compute
    (see `Gear.Physics.cycleMotorTurns`)
  - `maxSpeedRatio` — turns of the fastest animated gear per motor turn

-}
type alias MotionCycle =
    { motorTurns : Maybe Float
    , maxSpeedRatio : Float
    }


{-| The motion cycle of the given animated gears (typically `rotatingGearIds`).

The ratios come from the full gear graph, walked from the motor's driving gear
the same way the angles are, so gears left out of the set (glued, in a
submodel, not loaded) still carry the motion through to the ones in it. Set
members the motor does not reach are ignored. `Nothing` when nothing is
analysed, no driving gear is set, or no gear of the set is reached.

-}
motionCycle : Set GearId -> Model -> Maybe MotionCycle
motionCycle animated model =
    case ( model.gearGraph, model.motor.drivingGearId ) of
        ( Just graph, Just motorId ) ->
            let
                ratios =
                    Physics.propagateRatios graph motorId
                        |> Dict.filter (\gid _ -> Set.member gid animated)
                        |> Dict.values
            in
            if List.isEmpty ratios then
                Nothing

            else
                Just
                    { motorTurns = Physics.cycleMotorTurns ratios
                    , maxSpeedRatio =
                        ratios
                            |> List.map (\r -> toFloat r.num / toFloat (max 1 r.den))
                            |> List.maximum
                            |> Maybe.withDefault 1
                    }

        _ ->
            Nothing


{-| A top-level part that turns with a gear without being a gear: an axle the
gear sits on, or a part threaded onto a gear's axle. `file` and `transform` are
the part's line in the analysed model, so a host can find its placement.
-}
type alias DrivenPart =
    { drivingGearId : GearId
    , file : String
    , transform : Mat4.Mat4
    }


{-| The driven parts (see `DrivenPart`) turning with one of the given gears.
Parts outside the gear train, or on a gear not in the set, are left out.
-}
drivenPartsFor : Set GearId -> Model -> List DrivenPart
drivenPartsFor ids model =
    List.filter (\part -> Set.member part.drivingGearId ids) model.drivenParts


{-| Only the driven parts turning with one of the given gears, each rotated
about its own axis to its driving gear's current angle. Pair it with
`gearEntitiesFor` and hide the parts' static placements from the host's scene.
-}
drivenEntitiesFor : Set GearId -> Camera -> Style.Style -> Float -> Model -> List WebGL.Entity
drivenEntitiesFor ids =
    componentEntitiesWhere
        (\component ->
            case component.drivingGearId of
                Just gid ->
                    Set.member gid ids

                Nothing ->
                    False
        )


{-| Explicitly designate which detected gear acts as the motor (or `Nothing`
to revert to automatic BFS detection).
-}
setRequestedMotorIndex : Maybe Int -> Model -> Model
setRequestedMotorIndex req model =
    { model | requestedMotorIndex = req }


{-| Set the motor rotation speed in RPM. Negative values reverse the rotation.
-}
setMotorSpeed : Float -> Model -> Model
setMotorSpeed rpm model =
    Tuple.first (update (SetMotorSpeed rpm) model)


{-| Recompute each gear's level of detail from its distance to the camera,
starting from its previous LOD so the switch has hysteresis (see `Gear.Lod`).
Call after every update that may have moved the camera.
-}
refreshLods : Camera -> Model -> Model
refreshLods camera model =
    let
        viewPos =
            Camera.position camera
    in
    { model
        | gearLods =
            Dict.map
                (\id rendered ->
                    let
                        distance =
                            Vec3.distance viewPos rendered.center

                        previous =
                            Dict.get id model.gearLods |> Maybe.withDefault Lod.Full
                    in
                    Lod.chooseLod previous distance rendered.pitchRadius
                )
                model.gearMeshes
    }


setMotorGear : GearId -> Model -> Model
setMotorGear id model =
    case model.gearGraph |> Maybe.andThen (\graph -> Array.get id graph.instances) of
        Just gear ->
            if gear.spec.motorCapable && gear.spec.rotates then
                let
                    motor =
                        model.motor

                    playbackState =
                        model.playback

                    newMotor =
                        { motor | drivingGearId = Just id }

                    newAngles =
                        case model.gearGraph of
                            Just graph ->
                                Animate.gearAngles newMotor graph model.playback.currentTime

                            Nothing ->
                                Dict.empty
                in
                { model
                    | motor = newMotor
                    , playback = { playbackState | motorGearId = Just id }
                    , gearAngles = newAngles
                }

            else
                model

        Nothing ->
            model


{-| The gear under a screen point (canvas pixels), nearest to the eye first.
Gears are tested as spheres of their pitch radius.
-}
pickGear : Camera -> Int -> Int -> Float -> Float -> Model -> Maybe GearId
pickGear camera width height mouseX mouseY model =
    case model.gearGraph of
        Nothing ->
            Nothing

        Just graph ->
            let
                maybeRay =
                    Pick.screenRay camera width height mouseX mouseY
            in
            case maybeRay of
                Nothing ->
                    Nothing

                Just ( origin, dir ) ->
                    graph.instances
                        |> Array.toList
                        |> List.filterMap
                            (\inst ->
                                let
                                    center =
                                        Meshes.toYUpPoint (Mat4.transform inst.worldMatrix (Vec3.vec3 0 0 0))
                                in
                                Pick.raySphereHit origin dir center inst.spec.pitchRadius
                                    |> Maybe.map (\t -> ( t, inst.id ))
                            )
                        |> List.foldl
                            (\( t, gid ) best ->
                                case best of
                                    Nothing ->
                                        Just ( t, gid )

                                    Just ( bestT, bestId ) ->
                                        if t < bestT then
                                            Just ( t, gid )

                                        else
                                            Just ( bestT, bestId )
                            )
                            Nothing
                        |> Maybe.map Tuple.second



-- ── Rendering ─────────────────────────────────────────────────────────────────


{-| Everything the simulation draws: gears, rotating parts and axle arrows, in
that order. Meant for `Viewport.ViewConfig.extraEntities`.
-}
entities : Camera -> Style.Style -> Float -> Model -> List WebGL.Entity
entities camera style aspect model =
    gearEntities camera style aspect model
        ++ componentEntities camera style aspect model
        ++ componentArrows camera aspect model


{-| The moving parts as the snapshot path tracer reads them, as flat triangles
(see `Render.Snapshot`).

Every gear and axle-like component is included, each turned to its current
angle, the same poses `entities` draws. The static scene leaves these parts out,
so a host adds this list to the viewport's own triangles.

-}
snapshotTriangles : Model -> List Float
snapshotTriangles model =
    gearSnapshotFloatsWhere (\_ -> True) model
        ++ componentSnapshotFloatsWhere (\_ -> True) model


{-| Only the gears and driven components in `ids`, each turned to its current angle.
A host that keeps the rest of the model (static gears) in its own viewport scene
adds just the animated turning ones to the snapshot triangles.
-}
snapshotTrianglesFor : Set GearId -> Model -> List Float
snapshotTrianglesFor ids model =
    gearSnapshotFloatsWhere (\gid -> Set.member gid ids) model
        ++ componentSnapshotFloatsWhere
            (\component ->
                case component.drivingGearId of
                    Just gid ->
                        Set.member gid ids

                    Nothing ->
                        False
            )
            model


gearSnapshotFloatsWhere : (GearId -> Bool) -> Model -> List Float
gearSnapshotFloatsWhere include model =
    case model.gearGraph of
        Nothing ->
            []

        Just _ ->
            Dict.toList model.gearMeshes
                |> List.filter (\( gid, _ ) -> include gid)
                |> List.concatMap
                    (\( gid, rendered ) ->
                        let
                            angle =
                                Dict.get gid model.gearAngles
                                    |> Maybe.withDefault 0.0
                        in
                        Snapshot.placedTriangles
                            { matrix = Meshes.rotationAround angle rendered.axis rendered.center
                            , instanceColor = Shader.noInstanceColor
                            , finish = Solid
                            , ghost = False
                            }
                            rendered.surface
                    )


componentSnapshotFloatsWhere : (ComponentMeshRender -> Bool) -> Model -> List Float
componentSnapshotFloatsWhere include model =
    model.componentMeshes
        |> List.filter include
        |> List.concatMap
            (\component ->
                let
                    angle =
                        case component.drivingGearId of
                            Just gid ->
                                Dict.get gid model.gearAngles |> Maybe.withDefault 0.0

                            Nothing ->
                                0.0
                in
                Snapshot.placedTriangles
                    { matrix = Meshes.rotationAround angle component.axis component.rotationCenter
                    , instanceColor = Shader.noInstanceColor
                    , finish = Solid
                    , ghost = False
                    }
                    component.surface
            )


gearEntities : Camera -> Style.Style -> Float -> Model -> List WebGL.Entity
gearEntities =
    gearEntitiesWhere (\_ -> True)


{-| Only the gears in `ids`, each turned to its current angle. A host that keeps
the rest of the model (non-turning gears included) in its own static scene
draws just the turning ones with this, e.g. `gearEntitiesFor (rotatingGearIds model)`.
-}
gearEntitiesFor : Set GearId -> Camera -> Style.Style -> Float -> Model -> List WebGL.Entity
gearEntitiesFor ids =
    gearEntitiesWhere (\gid -> Set.member gid ids)


gearEntitiesWhere : (GearId -> Bool) -> Camera -> Style.Style -> Float -> Model -> List WebGL.Entity
gearEntitiesWhere include camera styleInput aspect model =
    case model.gearGraph of
        Nothing ->
            []

        Just graph ->
            let
                style =
                    Style.clampStyle styleInput

                viewMat =
                    Camera.viewMatrix camera

                projMat =
                    Camera.projectionMatrix aspect (Camera.nearPlane camera) (Camera.farPlane camera)

                viewPos =
                    Camera.position camera
            in
            graph.instances
                |> Array.toList
                |> List.filter (\inst -> include inst.id)
                |> List.filterMap
                    (\inst ->
                        case Dict.get inst.id model.gearMeshes of
                            Nothing ->
                                Nothing

                            Just rendered ->
                                if Pick.isSphereVisible camera aspect rendered.center inst.spec.pitchRadius then
                                    let
                                        angle =
                                            Dict.get inst.id model.gearAngles
                                                |> Maybe.withDefault 0.0

                                        modelMat =
                                            Meshes.rotationAround angle rendered.axis rendered.center

                                        meshForLod =
                                            case Dict.get inst.id model.gearLods of
                                                Just Lod.Simplified ->
                                                    rendered.lodMesh

                                                _ ->
                                                    rendered.mesh

                                        uniforms =
                                            { modelMatrix = modelMat
                                            , viewMatrix = viewMat
                                            , projectionMatrix = projMat
                                            , viewPosition = viewPos
                                            , lightDirection = style.lightDirection
                                            , instanceColor = Shader.noInstanceColor
                                            , ambientStrength = style.ambientStrength
                                            , lightStrength = style.lightStrength
                                            , specularStrength = style.specularStrength
                                            , specularPower = style.specularPower
                                            , rimStrength = style.rimStrength
                                            , rimPower = style.rimPower
                                            , vibrance = style.vibrance
                                            , metallic = 0.0
                                            , u_ghostMode = 0.0
                                            , u_ghostAlpha = 1.0
                                            }

                                        triangleEntity =
                                            WebGL.entityWith
                                                [ DepthTest.default ]
                                                Shader.vertexShader
                                                Shader.fragmentShader
                                                meshForLod
                                                uniforms

                                        -- Edges are skipped on the simplified LOD to keep cost down.
                                        edgeEntities =
                                            case Dict.get inst.id model.gearLods of
                                                Just Lod.Simplified ->
                                                    []

                                                _ ->
                                                    [ edgeEntity modelMat viewMat projMat style aspect rendered.edges ]
                                    in
                                    Just (triangleEntity :: edgeEntities)

                                else
                                    Nothing
                    )
                |> List.concat


componentEntities : Camera -> Style.Style -> Float -> Model -> List WebGL.Entity
componentEntities =
    componentEntitiesWhere (\_ -> True)


componentEntitiesWhere : (ComponentMeshRender -> Bool) -> Camera -> Style.Style -> Float -> Model -> List WebGL.Entity
componentEntitiesWhere include camera styleInput aspect model =
    let
        style =
            Style.clampStyle styleInput

        viewMat =
            Camera.viewMatrix camera

        projMat =
            Camera.projectionMatrix aspect (Camera.nearPlane camera) (Camera.farPlane camera)

        viewPos =
            Camera.position camera
    in
    model.componentMeshes
        |> List.filter include
        |> List.filter
            (\c ->
                let
                    orbitRadius =
                        Vec3.distance c.center c.rotationCenter
                in
                Pick.isSphereVisible camera aspect c.rotationCenter (orbitRadius + 10.0)
            )
        |> List.concatMap
            (\component ->
                let
                    angle =
                        case component.drivingGearId of
                            Just gid ->
                                Dict.get gid model.gearAngles |> Maybe.withDefault 0.0

                            Nothing ->
                                0.0

                    modelMat =
                        Meshes.rotationAround angle component.axis component.rotationCenter

                    uniforms =
                        { modelMatrix = modelMat
                        , viewMatrix = viewMat
                        , projectionMatrix = projMat
                        , viewPosition = viewPos
                        , lightDirection = style.lightDirection
                        , instanceColor = Shader.noInstanceColor
                        , ambientStrength = style.ambientStrength
                        , lightStrength = style.lightStrength
                        , specularStrength = style.specularStrength
                        , specularPower = style.specularPower
                        , rimStrength = style.rimStrength
                        , rimPower = style.rimPower
                        , vibrance = style.vibrance
                        , metallic = 0.0
                        , u_ghostMode = 0.0
                        , u_ghostAlpha = 1.0
                        }
                in
                [ WebGL.entityWith
                    [ DepthTest.default ]
                    Shader.vertexShader
                    Shader.fragmentShader
                    component.mesh
                    uniforms
                , edgeEntity modelMat viewMat projMat style aspect component.edges
                ]
            )


{-| Canvas height, in pixels, that edge widths are computed against.

`Viewport.ViewConfig.extraEntities` passes only the aspect ratio, not the canvas
size, so the edge shader's pixel-to-NDC scale uses this reference height. Moving
part outlines therefore come out at `edgeWidth * canvasHeight / edgeReferenceHeight`
pixels rather than exactly `edgeWidth`.

-}
edgeReferenceHeight : Float
edgeReferenceHeight =
    800.0


{-| Edge-line pass for one moving part, drawn with the same model matrix as its
triangle mesh. Mirrors the static scene's edge settings in `Render.Scene`.
-}
edgeEntity : Mat4.Mat4 -> Mat4.Mat4 -> Mat4.Mat4 -> Style.Style -> Float -> WebGL.Mesh EdgeVertex -> WebGL.Entity
edgeEntity modelMat viewMat projMat style aspect mesh =
    WebGL.entityWith
        [ DepthTest.lessOrEqual { write = False, near = 0, far = 1 }
        , Blend.add Blend.srcAlpha Blend.oneMinusSrcAlpha
        ]
        EdgeShader.vertexShader
        EdgeShader.fragmentShader
        mesh
        { modelMatrix = modelMat
        , viewMatrix = viewMat
        , projectionMatrix = projMat
        , edgeColor = style.edgeColor
        , viewportWidth = aspect * edgeReferenceHeight
        , viewportHeight = edgeReferenceHeight
        , lineWidth = style.edgeWidth
        }


componentArrows : Camera -> Float -> Model -> List WebGL.Entity
componentArrows camera aspect model =
    let
        viewMat =
            Camera.viewMatrix camera

        projMat =
            Camera.projectionMatrix aspect (Camera.nearPlane camera) (Camera.farPlane camera)
    in
    model.componentRenders
        |> List.filter (\c -> Pick.isSphereVisible camera aspect c.center 14.0)
        |> List.map
            (\component ->
                let
                    angle =
                        case component.drivingGearId of
                            Just gid ->
                                Dict.get gid model.gearAngles |> Maybe.withDefault 0.0

                            Nothing ->
                                0.0

                    modelMat =
                        Meshes.rotationAround angle component.axis component.center

                    uniforms =
                        { modelMatrix = modelMat
                        , viewMatrix = viewMat
                        , projectionMatrix = projMat
                        }
                in
                WebGL.entityWith
                    [ DepthTest.default ]
                    GuideShader.vertexShader
                    GuideShader.fragmentShader
                    component.mesh
                    uniforms
            )
