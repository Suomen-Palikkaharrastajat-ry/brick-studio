module LDraw.Connectivity exposing
    ( BallSize(..)
    , BoundingBox3D
    , CollisionMode(..)
    , ConnectionPoint
    , ConnectionType(..)
    , HingeStyle(..)
    , OBB
    , PartConnectivity
    , RotationalJoint(..)
    , SnapCandidate
    , SnapGuide(..)
    , SnapPriority(..)
    , TurntableSize(..)
    , WorldConnectionPoint
    , alignedContactCount
    , canonicalPart
    , checkCollisions
    , classifyPrimitive
    , collisionBoxes
    , connectivityIn
    , connectivityTable
    , defaultBox
    , defaultSnapDistance
    , effectiveEnvelope
    , extractConnections
    , extractFallbackConnectivity
    , extractPartConnectivity
    , geometryBounds
    , hasAntiStuds
    , hasOffAxisTechnicPoints
    , invertRigid
    , isAxleFemale
    , isAxleMale
    , isCompatible
    , isRotational
    , isSnapColliding
    , isStudRuled
    , isStudded
    , isUpright
    , knownCatalogEntry
    , knownCatalogKeys
    , knownCatalogPart
    , makeAxle
    , makeGear
    , makeGearPinHoles
    , makeSlope
    , makeTire
    , makeWheelRim
    , placementBoxes
    , primitiveKindByName
    , restBox
    , rotationalJoint
    , setGuideColliding
    , snapEnterDistance
    , snapReleaseDistance
    , solveSnap
    , solveSnapCandidates
    , solveSnapCandidatesWithPriority
    , solveSnapWithHysteresis
    , solveSnapWithHysteresisAndPredicate
    , solveSnapWithHysteresisAndPredicateWithPriority
    , solveSnapWithPredicate
    , solveSnapWithPredicateWithPriority
    , studOffset
    , testOBB
    , toOBB
    , transformDirection
    , transformPoint
    )

{-| Procedural connection point detection, magnetic snapping, and 3D SAT
bounding volume collision detection for LDraw models.

Supports studs, anti-studs, Technic pins and axles, clips, bars, bar holes
(hollow studs), hinges, turntables, and ball joints.

-}

import Dict exposing (Dict)
import LDraw.MovedParts as MovedParts
import LDraw.PrimitiveClass as PrimitiveClass exposing (Primitive, PrimitiveKind)
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Set


{-| Standard connection types used across the Lego and LDraw ecosystem.
-}
type ConnectionType
    = Stud
    | AntiStud
    | TechnicPinMale { length : Float, friction : Bool }
    | TechnicPinFemale { length : Float }
    | TechnicAxleMale { length : Float }
    | TechnicAxleFemale { length : Float }
    | ClipMale { width : Float }
    | BarFemale { diameter : Float }
    | BarHole { diameter : Float }
    | HingeMale HingeStyle
    | HingeFemale HingeStyle
    | TurntableTop TurntableSize
    | TurntableBase TurntableSize
    | BallMale BallSize
    | BallSocketFemale BallSize
    | WheelRim { diameter : Float }
    | WheelTire { diameter : Float }


{-| Hinge families: only halves of the same style mate.

  - `FingerHinge`: plates with 2/3 fingers on the end (4275b / 4276b), free.
  - `ClickHinge`: locking (click) hinges (44301a / 44302a, 44568 / 44570), 22.5° clicks.
  - `SwivelHinge`: swivel plates on a vertical pin (2429 / 2430), free.
  - `BrickHinge`: hinge brick base and top (3937 / 3938), free.

-}
type HingeStyle
    = FingerHinge
    | ClickHinge
    | SwivelHinge
    | BrickHinge


{-| Turntable sizes: only a top and a base of the same size mate.
-}
type TurntableSize
    = Plate2x2
    | Technic28
    | Technic60


{-| Ball joint sizes: only a ball and a socket of the same size mate.

  - `Joint8`: the 8 LDU ball joint of 14417 / 14418.
  - `Towball`: the r8 tow ball of 2736 / 6628 and the type 3 socket of 92013.
  - `Constraction`: the r12.8 Constraction ball 53585 and socket 60176.

-}
type BallSize
    = Joint8
    | Towball
    | Constraction


{-| The degree of freedom of a mated rotational pair (see `rotationalJoint`).
-}
type RotationalJoint
    = HingeJoint HingeStyle
    | TurntableJoint TurntableSize
    | BallJoint BallSize


{-| A local connection site on a part.
`normal` points outward along the connection engagement axis.
`tangent` provides the reference orientation for rotation snapping.
-}
type alias ConnectionPoint =
    { id : Int
    , connType : ConnectionType
    , localPosition : Vec3
    , normal : Vec3
    , tangent : Vec3
    }


{-| An axis-aligned 3D bounding box in local part space.
-}
type alias BoundingBox3D =
    { min : Vec3
    , max : Vec3
    }


{-| Connectivity and collision descriptor for a part.
-}
type alias PartConnectivity =
    { part : String
    , connections : List ConnectionPoint
    , boundingBoxes : List BoundingBox3D
    }


{-| A connection point transformed into world coordinates by its placement matrix.
-}
type alias WorldConnectionPoint =
    { placementId : Int
    , pointId : Int
    , connType : ConnectionType
    , worldPosition : Vec3
    , worldNormal : Vec3
    , worldTangent : Vec3
    }


{-| An Oriented Bounding Box in 3D for fast Separating Axis Theorem (SAT) tests.
-}
type alias OBB =
    { center : Vec3
    , halfExtents : Vec3
    , axisX : Vec3
    , axisY : Vec3
    , axisZ : Vec3
    }


{-| Collision resolution behaviour in the editor.
-}
type CollisionMode
    = CollisionStrict
    | CollisionSoft
    | CollisionOff


{-| How candidate snaps are ranked when more than one connection is reachable.
-}
type SnapPriority
    = MaximizeContacts
    | ClosestPoint


{-| Visual guide displayed in the WebGL overlay when snapping.
-}
type SnapGuide
    = StudRingGuide Vec3 Vec3 Bool
    | AxleAxisGuide Vec3 Vec3 Bool
    | ClipLockGuide Vec3 Vec3 Bool


{-| A solved magnetic snap alignment.
-}
type alias SnapCandidate =
    { draggedPoint : ConnectionPoint
    , targetPoint : WorldConnectionPoint
    , targetPlacementId : Int
    , targetWorldPosition : Vec3
    , targetWorldNormal : Vec3
    , snapMatrix : Mat4
    , distance : Float
    , guide : SnapGuide
    }


{-| Default magnetic snap activation threshold in LDU.
-}
defaultSnapDistance : Float
defaultSnapDistance =
    12.0


{-| Entry threshold for magnetic snapping in LDU.
-}
snapEnterDistance : Float
snapEnterDistance =
    12.0


{-| Release threshold for magnetic snapping hysteresis in LDU.
-}
snapReleaseDistance : Float
snapReleaseDistance =
    18.0



-- ── Compatibility ────────────────────────────────────────────────────────────


{-| Whether two connection types can physically interface.
-}
isCompatible : ConnectionType -> ConnectionType -> Bool
isCompatible a b =
    canConnect a b || canConnect b a


canConnect : ConnectionType -> ConnectionType -> Bool
canConnect a b =
    case ( a, b ) of
        ( Stud, AntiStud ) ->
            True

        ( TechnicPinMale _, TechnicPinFemale _ ) ->
            True

        ( TechnicAxleMale _, TechnicAxleFemale _ ) ->
            True

        ( TechnicAxleMale _, TechnicPinFemale _ ) ->
            True

        ( ClipMale _, BarFemale _ ) ->
            True

        ( BarFemale bar, BarHole hole ) ->
            abs (bar.diameter - hole.diameter) <= 0.5

        ( HingeMale s, HingeFemale t ) ->
            s == t

        ( TurntableTop top, TurntableBase base ) ->
            top == base

        ( BallMale ball, BallSocketFemale socket ) ->
            ball == socket

        ( WheelRim r, WheelTire t ) ->
            abs (r.diameter - t.diameter) <= 2.5

        _ ->
            False


{-| Whether a connection type is one half of a rotational joint: a hinge, a
turntable, or a ball joint.
-}
isRotational : ConnectionType -> Bool
isRotational conn =
    case conn of
        HingeMale _ ->
            True

        HingeFemale _ ->
            True

        TurntableTop _ ->
            True

        TurntableBase _ ->
            True

        BallMale _ ->
            True

        BallSocketFemale _ ->
            True

        _ ->
            False


{-| The joint two placed connection points form when they are mated halves of a
hinge, a turntable, or a ball joint: compatible types, positions within 1 LDU,
and, for hinges and turntables, parallel axes (|n·n| > 0.9; a ball turns any
way). Order does not matter.
-}
rotationalJoint : WorldConnectionPoint -> WorldConnectionPoint -> Maybe RotationalJoint
rotationalJoint a b =
    let
        together =
            Vec3.distance a.worldPosition b.worldPosition <= 1.0

        parallel =
            abs (Vec3.dot a.worldNormal b.worldNormal) > 0.9
    in
    if not (together && isRotational a.connType && isCompatible a.connType b.connType) then
        Nothing

    else
        case a.connType of
            HingeMale style ->
                if parallel then
                    Just (HingeJoint style)

                else
                    Nothing

            HingeFemale style ->
                if parallel then
                    Just (HingeJoint style)

                else
                    Nothing

            TurntableTop size ->
                if parallel then
                    Just (TurntableJoint size)

                else
                    Nothing

            TurntableBase size ->
                if parallel then
                    Just (TurntableJoint size)

                else
                    Nothing

            BallMale size ->
                Just (BallJoint size)

            BallSocketFemale size ->
                Just (BallJoint size)

            _ ->
                Nothing


isAxleMale : ConnectionType -> Bool
isAxleMale conn =
    case conn of
        TechnicAxleMale _ ->
            True

        _ ->
            False


isAxleFemale : ConnectionType -> Bool
isAxleFemale conn =
    case conn of
        TechnicAxleFemale _ ->
            True

        _ ->
            False


{-| Priority bias for connection candidate evaluation.
Negative bias favors higher priority matches (e.g. Stud-AntiStud, or AxleMale-AxleFemale over AxleMale-PinFemale).
-}
connectionPairBias : ConnectionType -> ConnectionType -> Float
connectionPairBias dragged target =
    if dragged == AntiStud && target == Stud then
        -0.5

    else if
        (isAxleMale dragged && isAxleFemale target)
            || (isAxleFemale dragged && isAxleMale target)
            || (isRotational dragged && isCompatible dragged target)
    then
        -3.0

    else
        case ( dragged, target ) of
            ( WheelRim _, WheelTire _ ) ->
                -4.0

            ( WheelTire _, WheelRim _ ) ->
                -4.0

            _ ->
                0.0



-- ── Vector & Coordinate Math ──────────────────────────────────────────────────


{-| Transform a direction vector by a 4x4 matrix and normalize it.
-}
transformDirection : Mat4 -> Vec3 -> Vec3
transformDirection matrix dir =
    let
        p0 =
            Mat4.transform matrix (vec3 0 0 0)

        p1 =
            Mat4.transform matrix dir

        d =
            Vec3.sub p1 p0

        len =
            Vec3.length d
    in
    if len < 1.0e-6 then
        dir

    else
        Vec3.scale (1 / len) d


{-| Transform a local connection point into world space.
-}
transformPoint : Mat4 -> Int -> ConnectionPoint -> WorldConnectionPoint
transformPoint matrix placementId point =
    { placementId = placementId
    , pointId = point.id
    , connType = point.connType
    , worldPosition = Mat4.transform matrix point.localPosition
    , worldNormal = transformDirection matrix point.normal
    , worldTangent = transformDirection matrix point.tangent
    }


{-| Invert a rigid 4x4 matrix (pure rotation + translation).
-}
invertRigid : Mat4 -> Mat4
invertRigid matrix =
    let
        m =
            Mat4.toRecord matrix

        tx =
            -(m.m11 * m.m14 + m.m21 * m.m24 + m.m31 * m.m34)

        ty =
            -(m.m12 * m.m14 + m.m22 * m.m24 + m.m32 * m.m34)

        tz =
            -(m.m13 * m.m14 + m.m23 * m.m24 + m.m33 * m.m34)
    in
    Mat4.fromRecord
        { m11 = m.m11
        , m12 = m.m21
        , m13 = m.m31
        , m14 = tx
        , m21 = m.m12
        , m22 = m.m22
        , m23 = m.m32
        , m24 = ty
        , m31 = m.m13
        , m32 = m.m23
        , m33 = m.m33
        , m34 = tz
        , m41 = 0
        , m42 = 0
        , m43 = 0
        , m44 = 1
        }


{-| Update the collision state on a snap guide.
-}
setGuideColliding : Bool -> SnapGuide -> SnapGuide
setGuideColliding col guide =
    case guide of
        StudRingGuide pos norm _ ->
            StudRingGuide pos norm col

        AxleAxisGuide pos ax _ ->
            AxleAxisGuide pos ax col

        ClipLockGuide pos norm _ ->
            ClipLockGuide pos norm col


{-| Build a right-handed orthonormal basis from a normal and a tangent hint.
-}
orthonormalBasis : Vec3 -> Vec3 -> { normal : Vec3, tangent : Vec3, bitangent : Vec3 }
orthonormalBasis normalRaw tangentHint =
    let
        nLen =
            Vec3.length normalRaw

        n =
            if nLen < 1.0e-6 then
                vec3 0 -1 0

            else
                Vec3.scale (1 / nLen) normalRaw

        dotNT =
            Vec3.dot tangentHint n

        proj =
            Vec3.sub tangentHint (Vec3.scale dotNT n)

        projLen =
            Vec3.length proj

        u =
            if projLen < 1.0e-6 then
                let
                    alt =
                        if abs (Vec3.getX n) < 0.9 then
                            vec3 1 0 0

                        else
                            vec3 0 1 0

                    altDot =
                        Vec3.dot alt n

                    altProj =
                        Vec3.sub alt (Vec3.scale altDot n)

                    altProjLen =
                        Vec3.length altProj
                in
                if altProjLen < 1.0e-6 then
                    vec3 1 0 0

                else
                    Vec3.scale (1 / altProjLen) altProj

            else
                Vec3.scale (1 / projLen) proj

        v =
            Vec3.cross n u
    in
    { normal = n, tangent = u, bitangent = v }



-- ── Snap Solver ──────────────────────────────────────────────────────────────


{-| Number of dragged connector sites that would engage this target placement
after a candidate transform. Ranking by this before pointer distance makes a
group snap prefer a full aligned contact grid over a closer one- or two-point
partial overlap.
-}
alignedContactCount : Mat4 -> Int -> List ConnectionPoint -> List WorldConnectionPoint -> Int
alignedContactCount snapMatrix targetPlacementId draggedPoints targetPoints =
    let
        targetsOnPlacement =
            List.filter (.placementId >> (==) targetPlacementId) targetPoints

        matchesTarget dragged =
            let
                draggedPosition =
                    Mat4.transform snapMatrix dragged.localPosition

                draggedNormal =
                    transformDirection snapMatrix dragged.normal
            in
            List.any
                (\target ->
                    -- the distance test first: it rejects nearly every target cheaply
                    if Vec3.distance draggedPosition target.worldPosition > 0.5 || not (isCompatible dragged.connType target.connType) then
                        False

                    else
                        let
                            desiredNormal =
                                targetDesiredNormal dragged.connType draggedNormal target.worldNormal
                        in
                        not (isDirectional dragged.connType)
                            || Vec3.dot draggedNormal desiredNormal
                            >= -0.2
                )
                targetsOnPlacement
    in
    List.filter matchesTarget draggedPoints |> List.length


{-| Find and score all compatible magnetic snap candidates within `maxDist`,
preferring candidates which engage more connector sites, then by score.
-}
solveSnapCandidates :
    Float
    -> Int
    -> Mat4
    -> List ConnectionPoint
    -> List WorldConnectionPoint
    -> List SnapCandidate
solveSnapCandidates maxDist rotationIndex currentMatrix draggedPoints targetPoints =
    solveSnapCandidatesWithPriority MaximizeContacts maxDist rotationIndex currentMatrix draggedPoints targetPoints


{-| Candidate generator with an explicit ranking strategy. `ClosestPoint` is
used for Shift-drag, which allows a user to choose a nearby staggered contact;
the default strategy prefers the largest aligned connector grid.
-}
solveSnapCandidatesWithPriority :
    SnapPriority
    -> Float
    -> Int
    -> Mat4
    -> List ConnectionPoint
    -> List WorldConnectionPoint
    -> List SnapCandidate
solveSnapCandidatesWithPriority priority maxDist rotationIndex currentMatrix draggedPoints targetPoints =
    let
        accessibleTargetPoints =
            List.filter isAccessibleTarget targetPoints

        evalPair ( draggedLocal, draggedWorldPos ) targetWorld =
            if not (isCompatible draggedLocal.connType targetWorld.connType) then
                Nothing

            else
                let
                    dist =
                        Vec3.distance draggedWorldPos targetWorld.worldPosition
                in
                if dist > maxDist then
                    Nothing

                else
                    let
                        draggedWorldNormal =
                            transformDirection currentMatrix draggedLocal.normal

                        desiredNormal =
                            targetDesiredNormal draggedLocal.connType draggedWorldNormal targetWorld.worldNormal

                        cosAngle =
                            Vec3.dot draggedWorldNormal desiredNormal
                    in
                    if isDirectional draggedLocal.connType && cosAngle < -0.2 then
                        Nothing

                    else
                        let
                            snapMat =
                                computeSnapMatrix currentMatrix rotationIndex draggedLocal targetWorld desiredNormal

                            originY =
                                Vec3.getY (Mat4.transform snapMat (vec3 0 0 0))

                            draggedY =
                                Vec3.getY (Mat4.transform snapMat draggedLocal.localPosition)

                            isPenetratingGround =
                                if abs (Vec3.getY targetWorld.worldNormal) > 0.7 && Vec3.getY targetWorld.worldPosition <= 0.5 then
                                    originY
                                        > 0.5
                                        || draggedY
                                        > 0.5
                                        || List.any (\pt -> Vec3.getY (Mat4.transform snapMat pt.localPosition) > 0.5) draggedPoints

                                else
                                    False
                        in
                        if isPenetratingGround then
                            Nothing

                        else
                            let
                                bias =
                                    connectionPairBias draggedLocal.connType targetWorld.connType

                                guide =
                                    makeGuide draggedLocal.connType targetWorld.worldPosition targetWorld.worldNormal False

                                contactCount =
                                    alignedContactCount snapMat targetWorld.placementId draggedPoints accessibleTargetPoints

                                contactBonus =
                                    case priority of
                                        MaximizeContacts ->
                                            toFloat (contactCount - 1) * 2.5

                                        ClosestPoint ->
                                            0.0

                                score =
                                    dist + (1.0 - cosAngle) * 5.0 + bias - contactBonus
                            in
                            Just
                                ( contactCount
                                , score
                                , { draggedPoint = draggedLocal
                                  , targetPoint = targetWorld
                                  , targetPlacementId = targetWorld.placementId
                                  , targetWorldPosition = targetWorld.worldPosition
                                  , targetWorldNormal = targetWorld.worldNormal
                                  , snapMatrix = snapMat
                                  , distance = dist
                                  , guide = guide
                                  }
                                )

        -- each dragged point's world position once, not once per target
        candidates =
            draggedPoints
                |> List.concatMap
                    (\d ->
                        List.filterMap (evalPair ( d, Mat4.transform currentMatrix d.localPosition )) accessibleTargetPoints
                    )

        rankedCandidates =
            List.sortBy (\( _, score, _ ) -> score) candidates
    in
    List.map (\( _, _, candidate ) -> candidate) rankedCandidates


{-| A target point a dragged part can reach: anti-studs facing down at or
below the ground plane (the underside of a part resting on the floor) are not.
The candidate search and the latched (hysteresis) path both use this filter.
-}
isAccessibleTarget : WorldConnectionPoint -> Bool
isAccessibleTarget tp =
    not (tp.connType == AntiStud && Vec3.getY tp.worldPosition >= -0.01 && Vec3.getY tp.worldNormal > 0.7)


{-| Solve the best magnetic snap transformation satisfying a validation predicate.
Returns the highest-scoring candidate for which `isValid candidate` is True.
-}
solveSnapWithPredicate :
    (SnapCandidate -> Bool)
    -> Float
    -> Int
    -> Mat4
    -> List ConnectionPoint
    -> List WorldConnectionPoint
    -> Maybe SnapCandidate
solveSnapWithPredicate isValid maxDist rotationIndex currentMatrix draggedPoints targetPoints =
    solveSnapWithPredicateWithPriority MaximizeContacts isValid maxDist rotationIndex currentMatrix draggedPoints targetPoints


{-| Solve the highest-priority magnetic snap candidate satisfying `isValid`.
-}
solveSnapWithPredicateWithPriority :
    SnapPriority
    -> (SnapCandidate -> Bool)
    -> Float
    -> Int
    -> Mat4
    -> List ConnectionPoint
    -> List WorldConnectionPoint
    -> Maybe SnapCandidate
solveSnapWithPredicateWithPriority priority isValid maxDist rotationIndex currentMatrix draggedPoints targetPoints =
    findFirst isValid (solveSnapCandidatesWithPriority priority maxDist rotationIndex currentMatrix draggedPoints targetPoints)


findFirst : (a -> Bool) -> List a -> Maybe a
findFirst predicate items =
    case items of
        [] ->
            Nothing

        first :: rest ->
            if predicate first then
                Just first

            else
                findFirst predicate rest


{-| Solve the best magnetic snap transformation between dragged connection points
and candidate target points in the scene.
-}
solveSnap :
    Float
    -> Int
    -> Mat4
    -> List ConnectionPoint
    -> List WorldConnectionPoint
    -> Maybe SnapCandidate
solveSnap maxDist rotationIndex currentMatrix draggedPoints targetPoints =
    solveSnapWithPredicate (\_ -> True) maxDist rotationIndex currentMatrix draggedPoints targetPoints


{-| Solve snap with magnetic hysteresis latching and a validation predicate:
If an active snap candidate is provided and satisfies `isValid`, the connection remains latched
as long as the dragged connection point stays within `releaseDist` and its orientation remains valid.
If a candidate within `enterDist` engages more connector sites, it replaces the active candidate even
inside the release radius. Otherwise, when distance exceeds `releaseDist`, orientation is incompatible,
`isValid` fails, or no active snap is present, candidate search evaluates candidates within `enterDist`
and picks the first that satisfies `isValid`.
-}
solveSnapWithHysteresisAndPredicate :
    (SnapCandidate -> Bool)
    -> Float
    -> Float
    -> Maybe SnapCandidate
    -> Int
    -> Mat4
    -> List ConnectionPoint
    -> List WorldConnectionPoint
    -> Maybe SnapCandidate
solveSnapWithHysteresisAndPredicate isValid enterDist releaseDist maybeActive rotationIndex currentMatrix draggedPoints targetPoints =
    solveSnapWithHysteresisAndPredicateWithPriority MaximizeContacts isValid enterDist releaseDist maybeActive rotationIndex currentMatrix draggedPoints targetPoints


{-| Solve with magnetic hysteresis and an explicit candidate ranking strategy.
The active candidate remains latched while valid and within `releaseDist`; when
searching, candidates follow `priority`.
-}
solveSnapWithHysteresisAndPredicateWithPriority :
    SnapPriority
    -> (SnapCandidate -> Bool)
    -> Float
    -> Float
    -> Maybe SnapCandidate
    -> Int
    -> Mat4
    -> List ConnectionPoint
    -> List WorldConnectionPoint
    -> Maybe SnapCandidate
solveSnapWithHysteresisAndPredicateWithPriority priority isValid enterDist releaseDist maybeActive rotationIndex currentMatrix draggedPoints targetPoints =
    let
        accessibleTargetPoints =
            List.filter isAccessibleTarget targetPoints
    in
    case maybeActive of
        Just active ->
            let
                draggedPos =
                    Mat4.transform currentMatrix active.draggedPoint.localPosition

                dist =
                    Vec3.distance draggedPos active.targetPoint.worldPosition
            in
            if dist <= releaseDist && isAccessibleTarget active.targetPoint then
                let
                    draggedWorldNormal =
                        transformDirection currentMatrix active.draggedPoint.normal

                    desiredNormal =
                        targetDesiredNormal active.draggedPoint.connType draggedWorldNormal active.targetPoint.worldNormal

                    cosAngle =
                        Vec3.dot draggedWorldNormal desiredNormal
                in
                if isDirectional active.draggedPoint.connType && cosAngle < -0.2 then
                    solveSnapWithPredicateWithPriority priority isValid enterDist rotationIndex currentMatrix draggedPoints targetPoints

                else
                    let
                        snapMat =
                            computeSnapMatrix currentMatrix rotationIndex active.draggedPoint active.targetPoint desiredNormal

                        guide =
                            makeGuide active.draggedPoint.connType active.targetPoint.worldPosition active.targetPoint.worldNormal False

                        candidate =
                            { active
                                | snapMatrix = snapMat
                                , distance = dist
                                , guide = guide
                            }
                    in
                    if isValid candidate then
                        let
                            bias =
                                connectionPairBias active.draggedPoint.connType active.targetPoint.connType

                            activeContactCount =
                                alignedContactCount snapMat active.targetPlacementId draggedPoints accessibleTargetPoints

                            activeContactBonus =
                                case priority of
                                    MaximizeContacts ->
                                        toFloat (activeContactCount - 1) * 2.5

                                    ClosestPoint ->
                                        0.0

                            activeScore =
                                dist + (1.0 - cosAngle) * 5.0 + bias - activeContactBonus

                            maybeAlternative =
                                solveSnapWithPredicateWithPriority priority isValid enterDist rotationIndex currentMatrix draggedPoints targetPoints
                        in
                        case maybeAlternative of
                            Just alternative ->
                                let
                                    altDraggedWorldNormal =
                                        transformDirection currentMatrix alternative.draggedPoint.normal

                                    altDesiredNormal =
                                        targetDesiredNormal alternative.draggedPoint.connType altDraggedWorldNormal alternative.targetPoint.worldNormal

                                    altCosAngle =
                                        Vec3.dot altDraggedWorldNormal altDesiredNormal

                                    altBias =
                                        connectionPairBias alternative.draggedPoint.connType alternative.targetPoint.connType

                                    altContactCount =
                                        alignedContactCount alternative.snapMatrix alternative.targetPlacementId draggedPoints accessibleTargetPoints

                                    altContactBonus =
                                        case priority of
                                            MaximizeContacts ->
                                                toFloat (altContactCount - 1) * 2.5

                                            ClosestPoint ->
                                                0.0

                                    alternativeScore =
                                        alternative.distance + (1.0 - altCosAngle) * 5.0 + altBias - altContactBonus
                                in
                                if alternativeScore < activeScore - 5.0 then
                                    Just alternative

                                else
                                    Just candidate

                            Nothing ->
                                Just candidate

                    else
                        solveSnapWithPredicateWithPriority priority isValid enterDist rotationIndex currentMatrix draggedPoints targetPoints

            else
                solveSnapWithPredicateWithPriority priority isValid enterDist rotationIndex currentMatrix draggedPoints targetPoints

        Nothing ->
            solveSnapWithPredicateWithPriority priority isValid enterDist rotationIndex currentMatrix draggedPoints targetPoints


{-| Solve snap with magnetic hysteresis latching:
If an active snap candidate is provided, the connection remains latched as long as
the dragged connection point stays within `releaseDist` (default 18.0 LDU) of the target.
If the distance exceeds `releaseDist` or no active snap is present, candidates are
searched within `enterDist` (default 12.0 LDU).
-}
solveSnapWithHysteresis :
    Float
    -> Float
    -> Maybe SnapCandidate
    -> Int
    -> Mat4
    -> List ConnectionPoint
    -> List WorldConnectionPoint
    -> Maybe SnapCandidate
solveSnapWithHysteresis enterDist releaseDist maybeActive rotationIndex currentMatrix draggedPoints targetPoints =
    solveSnapWithHysteresisAndPredicate (\_ -> True) enterDist releaseDist maybeActive rotationIndex currentMatrix draggedPoints targetPoints


isDirectional : ConnectionType -> Bool
isDirectional conn =
    case conn of
        Stud ->
            True

        AntiStud ->
            True

        ClipMale _ ->
            True

        BarFemale _ ->
            True

        BarHole _ ->
            True

        TurntableTop _ ->
            True

        TurntableBase _ ->
            True

        BallMale _ ->
            True

        BallSocketFemale _ ->
            True

        _ ->
            False


{-| Axis-like connections whose normal is sign-free: a pin, an axle, a bar or a
hinge's pivot axis seat either way round. Turntables and balls stay one-sided
(their normals face each other when mated).
-}
isBidirectionalAxis : ConnectionType -> Bool
isBidirectionalAxis conn =
    case conn of
        TechnicAxleMale _ ->
            True

        TechnicAxleFemale _ ->
            True

        TechnicPinMale _ ->
            True

        TechnicPinFemale _ ->
            True

        ClipMale _ ->
            True

        BarFemale _ ->
            True

        BarHole _ ->
            True

        HingeMale _ ->
            True

        HingeFemale _ ->
            True

        WheelRim _ ->
            True

        WheelTire _ ->
            True

        _ ->
            False


targetDesiredNormal : ConnectionType -> Vec3 -> Vec3 -> Vec3
targetDesiredNormal conn draggedWorldNormal targetWorldNormal =
    if isBidirectionalAxis conn then
        if Vec3.dot draggedWorldNormal targetWorldNormal < 0 then
            Vec3.negate targetWorldNormal

        else
            targetWorldNormal

    else
        Vec3.negate targetWorldNormal


rotateShortestArc : Vec3 -> Vec3 -> Vec3 -> Vec3
rotateShortestArc n1 n2 x =
    let
        c =
            Vec3.dot n1 n2
    in
    if c > 0.999999 then
        x

    else if c < -0.999999 then
        -- 180 degree flip around an orthogonal axis
        let
            axis =
                if abs (Vec3.getX n1) < 0.9 then
                    Vec3.normalize (Vec3.cross n1 (vec3 1 0 0))

                else
                    Vec3.normalize (Vec3.cross n1 (vec3 0 1 0))
        in
        Vec3.add (Vec3.scale (2.0 * Vec3.dot axis x) axis) (Vec3.negate x)

    else
        let
            v =
                Vec3.cross n1 n2

            factor =
                1.0 / (1.0 + c)
        in
        Vec3.add x (Vec3.add (Vec3.cross v x) (Vec3.scale factor (Vec3.cross v (Vec3.cross v x))))


computeSnapMatrix : Mat4 -> Int -> ConnectionPoint -> WorldConnectionPoint -> Vec3 -> Mat4
computeSnapMatrix currentMatrix rotationIndex draggedLocal targetWorld desiredNormal =
    let
        basisD =
            orthonormalBasis draggedLocal.normal draggedLocal.tangent

        draggedWorldNormal =
            transformDirection currentMatrix draggedLocal.normal

        draggedWorldTangent =
            transformDirection currentMatrix draggedLocal.tangent

        refTangent =
            rotateShortestArc draggedWorldNormal desiredNormal draggedWorldTangent

        basisT0 =
            orthonormalBasis desiredNormal refTangent

        step =
            modBy 4 (modBy 4 rotationIndex + 4)

        ( cosT, sinT ) =
            case step of
                0 ->
                    ( 1.0, 0.0 )

                1 ->
                    ( 0.0, 1.0 )

                2 ->
                    ( -1.0, 0.0 )

                _ ->
                    ( 0.0, -1.0 )

        uT =
            Vec3.add (Vec3.scale cosT basisT0.tangent) (Vec3.scale sinT basisT0.bitangent)

        vT =
            Vec3.cross desiredNormal uT

        -- Transform column j: R(e_j) = dot(e_j, Ud)*uT + dot(e_j, Vd)*vT + dot(e_j, Nd)*desiredNormal
        uDx =
            Vec3.getX basisD.tangent

        uDy =
            Vec3.getY basisD.tangent

        uDz =
            Vec3.getZ basisD.tangent

        vDx =
            Vec3.getX basisD.bitangent

        vDy =
            Vec3.getY basisD.bitangent

        vDz =
            Vec3.getZ basisD.bitangent

        nDx =
            Vec3.getX basisD.normal

        nDy =
            Vec3.getY basisD.normal

        nDz =
            Vec3.getZ basisD.normal

        col1 =
            Vec3.add (Vec3.scale uDx uT) (Vec3.add (Vec3.scale vDx vT) (Vec3.scale nDx desiredNormal))

        col2 =
            Vec3.add (Vec3.scale uDy uT) (Vec3.add (Vec3.scale vDy vT) (Vec3.scale nDy desiredNormal))

        col3 =
            Vec3.add (Vec3.scale uDz uT) (Vec3.add (Vec3.scale vDz vT) (Vec3.scale nDz desiredNormal))

        -- Rotate dragged local position by R:
        pLocal =
            draggedLocal.localPosition

        pLx =
            Vec3.getX pLocal

        pLy =
            Vec3.getY pLocal

        pLz =
            Vec3.getZ pLocal

        rotP =
            Vec3.add (Vec3.scale pLx col1) (Vec3.add (Vec3.scale pLy col2) (Vec3.scale pLz col3))

        trans =
            Vec3.sub targetWorld.worldPosition rotP
    in
    Mat4.fromRecord
        { m11 = Vec3.getX col1
        , m21 = Vec3.getY col1
        , m31 = Vec3.getZ col1
        , m41 = 0
        , m12 = Vec3.getX col2
        , m22 = Vec3.getY col2
        , m32 = Vec3.getZ col2
        , m42 = 0
        , m13 = Vec3.getX col3
        , m23 = Vec3.getY col3
        , m33 = Vec3.getZ col3
        , m43 = 0
        , m14 = Vec3.getX trans
        , m24 = Vec3.getY trans
        , m34 = Vec3.getZ trans
        , m44 = 1
        }


makeGuide : ConnectionType -> Vec3 -> Vec3 -> Bool -> SnapGuide
makeGuide conn pos normal isColliding =
    case conn of
        Stud ->
            StudRingGuide pos normal isColliding

        AntiStud ->
            StudRingGuide pos normal isColliding

        TechnicAxleMale _ ->
            AxleAxisGuide pos normal isColliding

        TechnicAxleFemale _ ->
            AxleAxisGuide pos normal isColliding

        TechnicPinMale _ ->
            AxleAxisGuide pos normal isColliding

        TechnicPinFemale _ ->
            AxleAxisGuide pos normal isColliding

        WheelRim _ ->
            AxleAxisGuide pos normal isColliding

        WheelTire _ ->
            AxleAxisGuide pos normal isColliding

        _ ->
            ClipLockGuide pos normal isColliding



-- ── Collision Detection (SAT) ────────────────────────────────────────────────


{-| Build an Oriented Bounding Box from a local bounding box and a transform matrix.
-}
toOBB : BoundingBox3D -> Mat4 -> OBB
toOBB box matrix =
    let
        centerLocal =
            Vec3.scale 0.5 (Vec3.add box.min box.max)

        halfLocal =
            Vec3.scale 0.5 (Vec3.sub box.max box.min)

        worldCenter =
            Mat4.transform matrix centerLocal

        axisX =
            transformDirection matrix (vec3 1 0 0)

        axisY =
            transformDirection matrix (vec3 0 1 0)

        axisZ =
            transformDirection matrix (vec3 0 0 1)

        scaleX =
            Vec3.length (Vec3.sub (Mat4.transform matrix (vec3 1 0 0)) (Mat4.transform matrix (vec3 0 0 0)))

        scaleY =
            Vec3.length (Vec3.sub (Mat4.transform matrix (vec3 0 1 0)) (Mat4.transform matrix (vec3 0 0 0)))

        scaleZ =
            Vec3.length (Vec3.sub (Mat4.transform matrix (vec3 0 0 1)) (Mat4.transform matrix (vec3 0 0 0)))

        halfExtents =
            vec3
                (abs (Vec3.getX halfLocal) * scaleX)
                (abs (Vec3.getY halfLocal) * scaleY)
                (abs (Vec3.getZ halfLocal) * scaleZ)
    in
    { center = worldCenter
    , halfExtents = halfExtents
    , axisX = axisX
    , axisY = axisY
    , axisZ = axisZ
    }


{-| Effective collision envelope that excludes external stud protrusions (height = 4 LDU),
preventing false collisions when studs enter compatible cavities or side-stud attachments.
-}
effectiveEnvelope : BoundingBox3D -> List ConnectionPoint -> BoundingBox3D
effectiveEnvelope box connections =
    let
        studs =
            List.filterMap
                (\c ->
                    case c.connType of
                        Stud ->
                            Just ( c.localPosition, c.normal )

                        _ ->
                            Nothing
                )
                connections

        ( newMinX, newMaxX ) =
            trimDimension Vec3.getX (Vec3.getX box.min) (Vec3.getX box.max) studs

        ( newMinY, newMaxY ) =
            trimDimension Vec3.getY (Vec3.getY box.min) (Vec3.getY box.max) studs

        ( newMinZ, newMaxZ ) =
            trimDimension Vec3.getZ (Vec3.getZ box.min) (Vec3.getZ box.max) studs
    in
    { min = vec3 newMinX newMinY newMinZ
    , max = vec3 newMaxX newMaxY newMaxZ
    }


{-| The box of a part without a table entry or geometry: a 1 × 1 brick with its
stud (LDraw, Y down).
-}
defaultBox : BoundingBox3D
defaultBox =
    { min = vec3 -10 -4 -10, max = vec3 10 24 10 }


{-| Every box a part collides with: each of its boxes as an `effectiveEnvelope`
(stud protrusions trimmed), or `defaultBox`'s envelope for a part without
boxes. Drags in the studio and Health's overlap check both use all of them,
so a part can sit in the step of a stepped part (a tyre's ring boxes, a curved
slope's levels) and cannot sit inside any of its boxes.
-}
collisionBoxes : PartConnectivity -> List BoundingBox3D
collisionBoxes conn =
    case conn.boundingBoxes of
        [] ->
            [ effectiveEnvelope defaultBox conn.connections ]

        boxes ->
            List.map (\box -> effectiveEnvelope box conn.connections) boxes


{-| The box a part rests by: its first box's `effectiveEnvelope` (the table
lists the box that reaches the part's bottom first), or `defaultBox`'s.
-}
restBox : PartConnectivity -> BoundingBox3D
restBox conn =
    effectiveEnvelope (List.head conn.boundingBoxes |> Maybe.withDefault defaultBox) conn.connections


{-| A placement's collision boxes as `checkCollisions` / `isSnapColliding`
entries: one `( id, matrix, box )` per box of `collisionBoxes`.
-}
placementBoxes : Int -> Mat4 -> PartConnectivity -> List ( Int, Mat4, BoundingBox3D )
placementBoxes id matrix conn =
    List.map (\box -> ( id, matrix, box )) (collisionBoxes conn)


trimDimension : (Vec3 -> Float) -> Float -> Float -> List ( Vec3, Vec3 ) -> ( Float, Float )
trimDimension getCoord minVal maxVal studs =
    let
        trimMin studBase faceVal =
            if faceVal < studBase - 0.1 && (studBase - faceVal) <= 4.5 then
                studBase

            else
                faceVal

        trimMax studBase faceVal =
            if faceVal > studBase + 0.1 && (faceVal - studBase) <= 4.5 then
                studBase

            else
                faceVal

        minStuds =
            studs
                |> List.filterMap
                    (\( p, n ) ->
                        if getCoord n < -0.7 then
                            Just (getCoord p)

                        else
                            Nothing
                    )

        maxStuds =
            studs
                |> List.filterMap
                    (\( p, n ) ->
                        if getCoord n > 0.7 then
                            Just (getCoord p)

                        else
                            Nothing
                    )

        newMin =
            case minStuds of
                [] ->
                    minVal

                bases ->
                    trimMin (List.foldl min 1.0e9 bases) minVal

        newMax =
            case maxStuds of
                [] ->
                    maxVal

                bases ->
                    trimMax (List.foldl max -1.0e9 bases) maxVal
    in
    ( newMin, newMax )


{-| 3D Separating Axis Theorem (SAT) test between two OBBs with a skin tolerance.
Returns True when the two boxes intersect by more than `tolerance`.
-}
testOBB : Float -> OBB -> OBB -> Bool
testOBB tolerance a b =
    let
        d =
            Vec3.sub b.center a.center

        axesA =
            [ a.axisX, a.axisY, a.axisZ ]

        axesB =
            [ b.axisX, b.axisY, b.axisZ ]

        crossAxes =
            List.concatMap
                (\ax ->
                    List.filterMap
                        (\bx ->
                            let
                                c =
                                    Vec3.cross ax bx

                                len =
                                    Vec3.length c
                            in
                            if len < 1.0e-5 then
                                Nothing

                            else
                                Just (Vec3.scale (1 / len) c)
                        )
                        axesB
                )
                axesA

        allAxes =
            axesA ++ axesB ++ crossAxes

        overlapsAlong axis =
            let
                rA =
                    abs (Vec3.dot a.axisX axis)
                        * Vec3.getX a.halfExtents
                        + abs (Vec3.dot a.axisY axis)
                        * Vec3.getY a.halfExtents
                        + abs (Vec3.dot a.axisZ axis)
                        * Vec3.getZ a.halfExtents

                rB =
                    abs (Vec3.dot b.axisX axis)
                        * Vec3.getX b.halfExtents
                        + abs (Vec3.dot b.axisY axis)
                        * Vec3.getY b.halfExtents
                        + abs (Vec3.dot b.axisZ axis)
                        * Vec3.getZ b.halfExtents

                dist =
                    abs (Vec3.dot d axis)
            in
            (rA + rB) - dist > tolerance
    in
    List.all overlapsAlong allAxes


{-| Check collisions between dragged placements and static scene placements.
Returns list of colliding placement ID pairs (draggedId, otherId).
-}
checkCollisions :
    Float
    -> List ( Int, Mat4, BoundingBox3D )
    -> List ( Int, Mat4, BoundingBox3D )
    -> List ( Int, Int )
checkCollisions tolerance draggedPlacements scenePlacements =
    let
        draggedOBBs =
            List.map (\( id, mat, box ) -> ( id, toOBB box mat )) draggedPlacements

        sceneOBBs =
            List.map (\( id, mat, box ) -> ( id, toOBB box mat )) scenePlacements
    in
    draggedOBBs
        |> List.concatMap
            (\( dragId, obbA ) ->
                sceneOBBs
                    |> List.filterMap
                        (\( sceneId, obbB ) ->
                            if dragId /= sceneId && testOBB tolerance obbA obbB then
                                Just ( dragId, sceneId )

                            else
                                Nothing
                        )
            )


{-| Check whether applying a snap candidate causes the dragged placements to collide with scene placements.
The lead part snapping to a target placement excludes `snap.targetPlacementId` so it does not collide
with the target placement it wraps around or connects to, while still checking collisions against all
other scene placements and checking follower parts against all scene placements.
-}
isSnapColliding :
    Float
    -> Int
    -> Mat4
    -> List ( Int, Mat4, BoundingBox3D )
    -> List ( Int, Mat4, BoundingBox3D )
    -> SnapCandidate
    -> Bool
isSnapColliding tolerance leadId leadOrigMatrix draggedOrigPlacements scenePlacements snap =
    let
        snapDeltaMat =
            Mat4.mul snap.snapMatrix (invertRigid leadOrigMatrix)

        draggedBoxes =
            draggedOrigPlacements
                |> List.map (\( id, origMat, box ) -> ( id, Mat4.mul snapDeltaMat origMat, box ))

        ( leadBoxes, otherBoxes ) =
            List.partition (\( id, _, _ ) -> id == leadId) draggedBoxes

        activeSceneBoxes =
            List.filter (\( id, _, _ ) -> id /= snap.targetPlacementId) scenePlacements

        collidingPairs =
            checkCollisions tolerance leadBoxes activeSceneBoxes
                ++ checkCollisions tolerance otherBoxes scenePlacements
    in
    not (List.isEmpty collidingPairs)



-- ── Connection Extraction (fallback for parts without a table entry) ─────────


{-| Extract connection points from parsed LDraw lines alone (nothing else is
loaded): the connection primitives they reference, read as
`extractFallbackConnectivity` reads them.
-}
extractConnections : List LDrawLine -> List ConnectionPoint
extractConnections lines =
    fallbackPoints (walkPrimitives (\_ -> Nothing) 0 Mat4.identity lines emptyWalk)


{-| A connection primitive referenced somewhere in a part: its class, its
transform in part space and its own local Y extent.
-}
type alias PrimitiveInstance =
    { kind : PrimitiveKind
    , name : String
    , matrix : Mat4
    , minY : Float
    , maxY : Float
    }


{-| What a walk over a part's lines found: connection primitives, friction rib
spots and the table points of known parts it references.
-}
type alias Walk =
    { primitives : List PrimitiveInstance
    , ribs : List Vec3
    , tablePoints : List ConnectionPoint
    }


emptyWalk : Walk
emptyWalk =
    { primitives = [], ribs = [], tablePoints = [] }


{-| How deep the fallback walks into sub-files (part → subpart → stud group →
…); the curated parts reach their connection primitives within 5 levels.
-}
fallbackMaxDepth : Int
fallbackMaxDepth =
    8


{-| A file name as the fallback compares it: lower case, `/` separators, no
leading `p/`, `48/` or `8/` (hi- and lo-res primitive folders).
-}
primitiveBaseName : String -> String
primitiveBaseName file =
    let
        name =
            normaliseFileName file

        dropPrefix prefix s =
            if String.startsWith prefix s then
                String.dropLeft (String.length prefix) s

            else
                s
    in
    name |> dropPrefix "p/" |> dropPrefix "48/" |> dropPrefix "8/"


normaliseFileName : String -> String
normaliseFileName file =
    String.toLower (String.replace "\\" "/" (String.trim file))


{-| The class of a connection primitive: the generated `LDraw.PrimitiveClass`
list (every primitive the curated parts use, with its own Y extent), else the
name rules of `primitiveKindByName` with a default extent.
-}
classifyPrimitive : String -> Maybe Primitive
classifyPrimitive file =
    let
        base =
            primitiveBaseName file
    in
    case Dict.get base PrimitiveClass.primitives of
        Just primitive ->
            Just primitive

        Nothing ->
            primitiveKindByName base
                |> Maybe.map
                    (\kind ->
                        case kind of
                            PrimitiveClass.Stud ->
                                { kind = kind, minY = -4, maxY = 0 }

                            PrimitiveClass.AntiStud ->
                                { kind = kind, minY = -4, maxY = 0 }

                            PrimitiveClass.PinMale ->
                                { kind = kind, minY = -20, maxY = 0 }

                            PrimitiveClass.PinMaleFriction ->
                                { kind = kind, minY = -20, maxY = 0 }

                            _ ->
                                { kind = kind, minY = 0, maxY = 1 }
                    )


{-| The class of a primitive by its base file name (see `primitiveBaseName`),
by the rules of the review tool's PRIMITIVES and AUXILIARY tables
(`scripts/generate-part-geometry-facts.mjs`). PrimitiveClassTest checks them
against every primitive in `LDraw.PrimitiveClass`.
-}
primitiveKindByName : String -> Maybe PrimitiveKind
primitiveKindByName file =
    let
        name =
            if String.endsWith ".dat" file then
                String.dropRight 4 file

            else
                file

        after prefix =
            if String.startsWith prefix name then
                Just (String.dropLeft (String.length prefix) name)

            else
                Nothing

        digits s =
            s /= "" && String.all Char.isDigit s

        optDigits s =
            String.all Char.isDigit s

        lowerAlnum s =
            String.all (\c -> Char.isDigit c || Char.isLower c) s

        afterIs prefix check =
            Maybe.map check (after prefix) == Just True

        fractionTube =
            case String.split "-" name of
                [ numerator, rest ] ->
                    let
                        denominatorLength =
                            String.toList rest |> takeWhileCount Char.isDigit
                    in
                    digits numerator
                        && denominatorLength
                        > 0
                        && String.startsWith "stud4" (String.dropLeft denominatorLength rest)
                        && lowerAlnum (String.dropLeft (denominatorLength + 5) rest)

                _ ->
                    False

        isStud =
            List.member name [ "stud", "studa", "stud2", "stud2a", "stud6", "stud6a", "stud10", "stud15" ]
                || afterIs "studp" digits
                || String.startsWith "stud-logo" name
                || String.startsWith "stud2-logo" name

        isAntiStud =
            fractionTube
                || afterIs "stud4" lowerAlnum
                || afterIs "stud3" lowerAlnum
                || List.member name [ "stud18a", "stud23d", "stud2s", "stud2s2", "tube" ]
                || afterIs "studtube" optDigits

        isPinHole =
            List.member name [ "peghole", "pinhole", "beamhole", "beamhol2", "connhole" ]
                || afterIs "connhol" digits
                || afterIs "wpinhol" optDigits

        isAxleProfile =
            name
                == "axlehole"
                || afterIs "axlehol" digits
                || afterIs "axleho" digits
                || (case String.toList name of
                        'a' :: 'x' :: 'l' :: d :: rest ->
                            let
                                tail =
                                    String.fromList rest
                            in
                            Char.isDigit d
                                && (tail
                                        == "hole"
                                        || (String.startsWith "hol" tail && digits (String.dropLeft 3 tail))
                                        || (String.startsWith "ho" tail && digits (String.dropLeft 2 tail))
                                   )

                        _ ->
                            False
                   )

        isAuxiliary =
            afterIs "confricrib" optDigits
                || List.member name [ "fric", "connectring", "stud2s2e", "steerend", "empty", "stud7", "stud8" ]
                || afterIs "connectcollar" optDigits
                || afterIs "connectslit" optDigits
                || afterIs "npeghol" lowerAlnum
                || afterIs "st4jfil" digits
                || afterIs "boxjcyl" digits
                || afterIs "ridge" (String.all Char.isLower)
                || afterIs "bush" lowerAlnum
                || (case after "cylj" |> Maybe.map (String.split "x") of
                        Just [ a, b ] ->
                            digits a && digits b

                        _ ->
                            False
                   )
    in
    if isStud then
        Just PrimitiveClass.Stud

    else if isAntiStud then
        Just PrimitiveClass.AntiStud

    else if isPinHole then
        Just PrimitiveClass.PinHole

    else if isAxleProfile then
        if List.member name [ "axlehol8", "axleho10" ] then
            Just PrimitiveClass.AxleBody

        else if name == "axleho12" then
            Just PrimitiveClass.AxleFiller

        else
            Just PrimitiveClass.AxleProfile

    else if name == "axle" || afterIs "axleend" optDigits then
        Just PrimitiveClass.AxleEnd

    else if name == "connect" || afterIs "connect" digits then
        Just PrimitiveClass.PinMale

    else if afterIs "confric" optDigits then
        Just PrimitiveClass.PinMaleFriction

    else if name == "wpin" || afterIs "wpin" (\s -> digits s || (String.endsWith "a" s && digits (String.dropRight 1 s))) then
        Just PrimitiveClass.WheelPin

    else if afterIs "clip" digits then
        Just PrimitiveClass.Clip

    else if afterIs "clh" (String.all (\c -> Char.isDigit c || Char.isLower c || c == '-')) then
        Just PrimitiveClass.ClickHinge

    else if afterIs "h" digits then
        Just PrimitiveClass.HingeFinger

    else if List.member name [ "joint8ball", "towball" ] then
        Just PrimitiveClass.Ball

    else if name == "socket" || afterIs "joint8socket" optDigits then
        Just PrimitiveClass.BallSocket

    else if afterIs "tooth" lowerAlnum then
        Just PrimitiveClass.GearTooth

    else if isAuxiliary then
        Just PrimitiveClass.Auxiliary

    else
        Nothing


takeWhileCount : (a -> Bool) -> List a -> Int
takeWhileCount predicate items =
    case items of
        first :: rest ->
            if predicate first then
                1 + takeWhileCount predicate rest

            else
                0

        [] ->
            0


{-| Walk a part's lines into its sub-files (`resolve`, names normalised like
the part cache's), collecting connection primitives, friction ribs and the
table points of known parts. Connection primitives are not walked into.
-}
walkPrimitives : (String -> Maybe (List LDrawLine)) -> Int -> Mat4 -> List LDrawLine -> Walk -> Walk
walkPrimitives resolve depth matrix lines walk =
    if depth > fallbackMaxDepth then
        walk

    else
        List.foldl
            (\line acc ->
                case line of
                    SubFileRef sub ->
                        let
                            comb =
                                Mat4.mul matrix sub.transform

                            name =
                                normaliseFileName sub.file
                        in
                        case classifyPrimitive name of
                            Just primitive ->
                                case primitive.kind of
                                    PrimitiveClass.Auxiliary ->
                                        if String.startsWith "confricrib" (primitiveBaseName name) then
                                            { acc | ribs = Mat4.transform comb (vec3 0 0 0) :: acc.ribs }

                                        else
                                            acc

                                    PrimitiveClass.GearTooth ->
                                        acc

                                    PrimitiveClass.ClickHinge ->
                                        acc

                                    PrimitiveClass.HingeFinger ->
                                        acc

                                    kind ->
                                        { acc
                                            | primitives =
                                                { kind = kind
                                                , name = primitiveBaseName name
                                                , matrix = comb
                                                , minY = primitive.minY
                                                , maxY = primitive.maxY
                                                }
                                                    :: acc.primitives
                                        }

                            Nothing ->
                                case knownCatalogPart name of
                                    Just catalogPart ->
                                        { acc
                                            | tablePoints =
                                                List.map
                                                    (\point ->
                                                        { point
                                                            | localPosition = Mat4.transform comb point.localPosition
                                                            , normal = transformDirection comb point.normal
                                                            , tangent = transformDirection comb point.tangent
                                                        }
                                                    )
                                                    catalogPart.connections
                                                    ++ acc.tablePoints
                                        }

                                    Nothing ->
                                        case resolveFile resolve name of
                                            Just subLines ->
                                                walkPrimitives resolve (depth + 1) comb subLines acc

                                            Nothing ->
                                                acc

                    _ ->
                        acc
            )
            walk
            lines


{-| Look a file up as given, else normalised (lower case, `/` separators).
-}
resolveFile : (String -> Maybe (List LDrawLine)) -> String -> Maybe (List LDrawLine)
resolveFile resolve name =
    case resolve name of
        Just lines ->
            Just lines

        Nothing ->
            let
                normalised =
                    normaliseFileName name
            in
            if normalised /= name then
                resolve normalised

            else
                Nothing


{-| A primitive's segment along its own local Y axis, in part space.
-}
type alias Segment =
    { a : Vec3
    , b : Vec3
    , dir : Vec3
    , kinds : List PrimitiveKind
    }


{-| Collinear segments merged into one run: the line through `origin` along
`dir`, from `t0` to `t1`.
-}
type alias Run =
    { origin : Vec3
    , dir : Vec3
    , t0 : Float
    , t1 : Float
    , kinds : List PrimitiveKind
    }


segmentOf : PrimitiveInstance -> Segment
segmentOf instance =
    let
        a =
            Mat4.transform instance.matrix (vec3 0 instance.minY 0)

        b =
            Mat4.transform instance.matrix (vec3 0 instance.maxY 0)

        along =
            Vec3.sub b a

        dir =
            if Vec3.length along > 1.0e-6 then
                canonicalAxis (Vec3.normalize along)

            else
                canonicalAxis (safeNormalize (transformDirection instance.matrix (vec3 0 1 0)))
    in
    { a = a, b = b, dir = dir, kinds = [ instance.kind ] }


safeNormalize : Vec3 -> Vec3
safeNormalize v =
    if Vec3.length v < 1.0e-9 then
        vec3 0 1 0

    else
        Vec3.normalize v


{-| A sign-free axis: its first clearly non-zero component is positive.
-}
canonicalAxis : Vec3 -> Vec3
canonicalAxis v =
    let
        firstNonZero =
            [ Vec3.getX v, Vec3.getY v, Vec3.getZ v ] |> List.filter (\c -> abs c > 1.0e-6) |> List.head |> Maybe.withDefault 1
    in
    if firstNonZero < 0 then
        Vec3.negate v

    else
        v


{-| Merge collinear segments whose extents are at most `gap` LDU apart into runs
(repeatedly, so a later segment can bridge two runs).
-}
mergeSegments : Float -> List Segment -> List Run
mergeSegments gap segments =
    let
        toRun s =
            let
                ta =
                    0

                tb =
                    Vec3.dot (Vec3.sub s.b s.a) s.dir
            in
            { origin = s.a, dir = s.dir, t0 = min ta tb, t1 = max ta tb, kinds = s.kinds }
    in
    mergeRuns gap (List.map toRun segments)


mergeRuns : Float -> List Run -> List Run
mergeRuns gap runs =
    let
        step run merged =
            case findJoin run merged of
                Just ( joined, rest ) ->
                    joinRuns joined run :: rest

                Nothing ->
                    merged ++ [ run ]

        findJoin run merged =
            case List.partition (canJoin gap run) merged of
                ( first :: others, rest ) ->
                    Just ( first, others ++ rest )

                ( [], _ ) ->
                    Nothing

        once =
            List.foldl step [] runs
    in
    if List.length once == List.length runs then
        once

    else
        mergeRuns gap once


canJoin : Float -> Run -> Run -> Bool
canJoin gap r g =
    let
        parallel =
            abs (abs (Vec3.dot g.dir r.dir) - 1) < 1.0e-3

        off =
            Vec3.sub r.origin g.origin

        perp =
            Vec3.length (Vec3.sub off (Vec3.scale (Vec3.dot off g.dir) g.dir))

        ( lo, hi ) =
            spanOn g r
    in
    parallel && perp <= 0.5 && lo <= g.t1 + gap && hi >= g.t0 - gap


{-| The extent of run `r` measured along run `g`'s line.
-}
spanOn : Run -> Run -> ( Float, Float )
spanOn g r =
    let
        at t =
            Vec3.dot (Vec3.sub (Vec3.add r.origin (Vec3.scale t r.dir)) g.origin) g.dir

        ends =
            [ at r.t0, at r.t1 ]
    in
    ( List.minimum ends |> Maybe.withDefault 0, List.maximum ends |> Maybe.withDefault 0 )


joinRuns : Run -> Run -> Run
joinRuns g r =
    let
        ( lo, hi ) =
            spanOn g r
    in
    { g | t0 = min g.t0 lo, t1 = max g.t1 hi, kinds = g.kinds ++ r.kinds }


runCentre : Run -> Vec3
runCentre run =
    Vec3.add run.origin (Vec3.scale ((run.t0 + run.t1) / 2) run.dir)


runLength : Run -> Float
runLength run =
    run.t1 - run.t0


{-| The connection points of a walk, ids from 1: table points of known
sub-parts as they are, then (deduplicated within 0.5 LDU per type) studs at
their base, anti-studs at their open end, one pin per pin end (a plain pin end
with friction ribs on it is a friction pin), one axle point per 20 LDU of each
axle run, and a hole's centre and both entrances for each hole run. A run of
axle profiles is an axle when it holds an axle end or body marker
(`axlehol8`, `axleho10`), else a hole; filler (`axleho12`) alone is neither.
Pin hole pieces up to 17 LDU apart are one hole (a beam hole drawn as two rims).
-}
fallbackPoints : Walk -> List ConnectionPoint
fallbackPoints walk =
    let
        instances =
            List.reverse walk.primitives

        ofKinds kinds =
            List.filter (\i -> List.member i.kind kinds) instances

        point connType position normal tangent =
            { id = 0, connType = connType, localPosition = position, normal = safeNormalize normal, tangent = safeNormalize tangent }

        studs =
            ofKinds [ PrimitiveClass.Stud ]
                |> List.map (\i -> point Stud (Mat4.transform i.matrix (vec3 0 0 0)) (transformDirection i.matrix (vec3 0 -1 0)) (transformDirection i.matrix (vec3 1 0 0)))

        antiStuds =
            ofKinds [ PrimitiveClass.AntiStud ]
                |> List.map (\i -> point AntiStud (Mat4.transform i.matrix (vec3 0 i.minY 0)) (transformDirection i.matrix (vec3 0 -1 0)) (transformDirection i.matrix (vec3 1 0 0)))

        axleRuns =
            ofKinds [ PrimitiveClass.AxleProfile, PrimitiveClass.AxleBody, PrimitiveClass.AxleFiller, PrimitiveClass.AxleEnd ]
                |> List.map segmentOf
                |> mergeSegments 1
                |> List.filter (\run -> not (List.all ((==) PrimitiveClass.AxleFiller) run.kinds))

        isAxleBody run =
            List.any (\k -> k == PrimitiveClass.AxleEnd || k == PrimitiveClass.AxleBody) run.kinds

        axles =
            axleRuns
                |> List.filter isAxleBody
                |> mergeRuns 4
                |> List.concatMap
                    (\run ->
                        let
                            len =
                                runLength run

                            count =
                                max 1 (round (len / 20))
                        in
                        List.range 0 (count - 1)
                            |> List.map
                                (\i ->
                                    point (TechnicAxleMale { length = len })
                                        (Vec3.add (runCentre run) (Vec3.scale ((toFloat i - toFloat (count - 1) / 2) * 20) run.dir))
                                        run.dir
                                        (perpendicular run.dir)
                                )
                    )

        axleHoles =
            axleRuns
                |> List.filter (not << isAxleBody)
                |> mergeRuns 4
                |> List.concatMap (\run -> runHolePoints (TechnicAxleFemale { length = runLength run }) run)

        pinHoles =
            ofKinds [ PrimitiveClass.PinHole ]
                |> List.map segmentOf
                |> mergeSegments 17
                |> List.concatMap (\run -> runHolePoints (TechnicPinFemale { length = runLength run }) run)

        pins =
            ofKinds [ PrimitiveClass.PinMale, PrimitiveClass.PinMaleFriction, PrimitiveClass.WheelPin ]
                |> List.map
                    (\i ->
                        let
                            s =
                                segmentOf i

                            centre =
                                Vec3.scale 0.5 (Vec3.add s.a s.b)

                            len =
                                Vec3.distance s.a s.b

                            ribbed =
                                List.any
                                    (\rib ->
                                        let
                                            off =
                                                Vec3.sub rib centre

                                            along =
                                                Vec3.dot off s.dir
                                        in
                                        Vec3.length (Vec3.sub off (Vec3.scale along s.dir)) < 1 && abs along <= len / 2 + 2
                                    )
                                    walk.ribs

                            friction =
                                i.kind == PrimitiveClass.PinMaleFriction || (i.kind == PrimitiveClass.PinMale && ribbed)

                            outward =
                                if Vec3.dot centre s.dir < -0.5 then
                                    Vec3.negate s.dir

                                else
                                    s.dir
                        in
                        point (TechnicPinMale { length = len, friction = friction }) centre outward (perpendicular outward)
                    )

        clips =
            ofKinds [ PrimitiveClass.Clip ]
                |> List.map (\i -> point (ClipMale { width = 4.0 }) (Mat4.transform i.matrix (vec3 0 0 0)) (transformDirection i.matrix (vec3 0 0 1)) (transformDirection i.matrix (vec3 1 0 0)))

        balls =
            instances
                |> List.filterMap
                    (\i ->
                        let
                            at connType normal =
                                Just (point connType (Mat4.transform i.matrix (vec3 0 0 0)) (transformDirection i.matrix normal) (transformDirection i.matrix (vec3 1 0 0)))
                        in
                        case ( i.kind, i.name ) of
                            ( PrimitiveClass.Ball, "joint8ball.dat" ) ->
                                at (BallMale Joint8) (vec3 0 -1 0)

                            ( PrimitiveClass.Ball, "towball.dat" ) ->
                                at (BallMale Towball) (vec3 0 -1 0)

                            ( PrimitiveClass.BallSocket, name ) ->
                                if String.startsWith "joint8socket" name then
                                    at (BallSocketFemale Joint8) (vec3 0 1 0)

                                else
                                    Nothing

                            _ ->
                                Nothing
                    )
    in
    (List.reverse walk.tablePoints
        ++ dedupePoints (studs ++ antiStuds ++ axles ++ axleHoles ++ pinHoles ++ pins ++ clips ++ balls)
    )
        |> List.indexedMap (\i p -> { p | id = i + 1 })


{-| A hole run's centre (normal along the run) and both entrances (normals
facing out of each end); a run shorter than 2 LDU is its centre alone.
-}
runHolePoints : ConnectionType -> Run -> List ConnectionPoint
runHolePoints connType run =
    let
        centre =
            runCentre run

        half =
            runLength run / 2

        at position normal =
            { id = 0, connType = connType, localPosition = position, normal = normal, tangent = perpendicular normal }
    in
    if half < 1 then
        [ at centre run.dir ]

    else
        [ at centre run.dir
        , at (Vec3.add centre (Vec3.scale half run.dir)) run.dir
        , at (Vec3.sub centre (Vec3.scale half run.dir)) (Vec3.negate run.dir)
        ]


{-| A unit vector across `axis`.
-}
perpendicular : Vec3 -> Vec3
perpendicular axis =
    if abs (Vec3.getY axis) > 0.9 then
        vec3 1 0 0

    else
        safeNormalize (Vec3.cross (vec3 0 1 0) axis)


{-| Drop a point that repeats an earlier one of the same type within 0.5 LDU
(partial tube walls at one spot, a hole drawn twice).
-}
dedupePoints : List ConnectionPoint -> List ConnectionPoint
dedupePoints points =
    List.foldl
        (\p kept ->
            if List.any (\q -> q.connType == p.connType && Vec3.distance q.localPosition p.localPosition < 0.5) kept then
                kept

            else
                p :: kept
        )
        []
        points
        |> List.reverse



-- ── Standard Catalog & Recursive Extraction ──────────────────────────────────


{-| Get connectivity for a part: its table entry (`knownCatalogPart`, aliases
followed), else `extractFallbackConnectivity` from its lines.
-}
extractPartConnectivity : String -> (String -> Maybe (List LDrawLine)) -> PartConnectivity
extractPartConnectivity partName lineResolver =
    case knownCatalogPart partName of
        Just pc ->
            pc

        Nothing ->
            extractFallbackConnectivity partName lineResolver


{-| `extractPartConnectivity` for each distinct name of `names`, worked out once:
a drag or a placement pass looks parts up in it (`connectivityIn`) instead of
walking an untabled part's geometry again for every placement and every event.
-}
connectivityTable : (String -> Maybe (List LDrawLine)) -> List String -> Dict String PartConnectivity
connectivityTable lineResolver names =
    List.foldl
        (\name table ->
            if Dict.member name table then
                table

            else
                Dict.insert name (extractPartConnectivity name lineResolver) table
        )
        Dict.empty
        names


{-| A part's connectivity from a `connectivityTable`, else worked out now.
-}
connectivityIn : Dict String PartConnectivity -> (String -> Maybe (List LDrawLine)) -> String -> PartConnectivity
connectivityIn table lineResolver name =
    case Dict.get name table of
        Just conn ->
            conn

        Nothing ->
            extractPartConnectivity name lineResolver


{-| Connectivity read from a part's geometry, ignoring its own table entry:
the connection primitives found by walking its lines and sub-files (always,
to any depth up to 8, names normalised like the part cache's; known sub-parts
contribute their table points), see `fallbackPoints`. The box is the part's
geometry bounds (`geometryBounds`) when its geometry is loaded, else one
inferred from the points (`inferBounds`).
-}
extractFallbackConnectivity : String -> (String -> Maybe (List LDrawLine)) -> PartConnectivity
extractFallbackConnectivity partName lineResolver =
    let
        lines =
            resolveFile lineResolver partName |> Maybe.withDefault []

        points =
            fallbackPoints (walkPrimitives lineResolver 0 Mat4.identity lines emptyWalk)

        box =
            case geometryBounds lineResolver lines of
                Just bounds ->
                    bounds

                Nothing ->
                    inferBounds points
    in
    { part = partName
    , connections = points
    , boundingBoxes = [ box ]
    }


{-| The bounds of a part's loaded geometry: every triangle and quad of its
lines and sub-files (`resolve`, up to 6 levels deep), with each stud's top
(4 LDU above its base) even when the stud primitive is not loaded. `Nothing`
when no geometry is loaded. Health and the studio measure untabled parts with
it, so both see the same box.
-}
geometryBounds : (String -> Maybe (List LDrawLine)) -> List LDrawLine -> Maybe BoundingBox3D
geometryBounds resolve lines =
    geometryExtent resolve 0 Mat4.identity lines Nothing


geometryExtent : (String -> Maybe (List LDrawLine)) -> Int -> Mat4 -> List LDrawLine -> Maybe BoundingBox3D -> Maybe BoundingBox3D
geometryExtent resolve depth matrix lines acc =
    if depth > 6 then
        acc

    else
        List.foldl
            (\line box ->
                case line of
                    Triangle t ->
                        List.foldl (\p b -> growBounds (Mat4.transform matrix p) b) box [ t.p1, t.p2, t.p3 ]

                    Quad q ->
                        List.foldl (\p b -> growBounds (Mat4.transform matrix p) b) box [ q.p1, q.p2, q.p3, q.p4 ]

                    SubFileRef sub ->
                        let
                            comb =
                                Mat4.mul matrix sub.transform

                            withStudTop =
                                case classifyPrimitive sub.file of
                                    Just { kind } ->
                                        if kind == PrimitiveClass.Stud then
                                            growBounds (Mat4.transform comb (vec3 0 -4 0)) box

                                        else
                                            box

                                    Nothing ->
                                        box
                        in
                        case resolveFile resolve sub.file of
                            Just subLines ->
                                geometryExtent resolve (depth + 1) comb subLines withStudTop

                            Nothing ->
                                withStudTop

                    _ ->
                        box
            )
            acc
            lines


growBounds : Vec3 -> Maybe BoundingBox3D -> Maybe BoundingBox3D
growBounds p box =
    case box of
        Nothing ->
            Just { min = p, max = p }

        Just b ->
            Just
                { min = vec3 (min (Vec3.getX p) (Vec3.getX b.min)) (min (Vec3.getY p) (Vec3.getY b.min)) (min (Vec3.getZ p) (Vec3.getZ b.min))
                , max = vec3 (max (Vec3.getX p) (Vec3.getX b.max)) (max (Vec3.getY p) (Vec3.getY b.max)) (max (Vec3.getZ p) (Vec3.getZ b.max))
                }


inferBounds : List ConnectionPoint -> BoundingBox3D
inferBounds points =
    case points of
        [] ->
            { min = vec3 -10 -4 -10, max = vec3 10 24 10 }

        first :: rest ->
            let
                -- How far a point's connector sticks out of the body along its normal.
                protrusion pt =
                    if pt.connType == Stud then
                        4

                    else
                        0

                -- How far the body reaches behind a vertical point: to the nearest
                -- opposite face (a plate's anti-studs 8 LDU below its studs), else
                -- a brick's 24 LDU.
                bodyDepth pt =
                    points
                        |> List.filterMap
                            (\other ->
                                let
                                    behind =
                                        Vec3.dot (Vec3.sub other.localPosition pt.localPosition) (Vec3.negate pt.normal)
                                in
                                if Vec3.dot other.normal pt.normal < -0.7 && behind > 0.5 then
                                    Just behind

                                else
                                    Nothing
                            )
                        |> List.minimum
                        |> Maybe.withDefault 24

                pointExtents pt =
                    let
                        p =
                            pt.localPosition

                        n =
                            pt.normal

                        padX =
                            if abs (Vec3.getX n) > 0.7 then
                                if Vec3.getX n < 0 then
                                    ( Vec3.getX p - 4, Vec3.getX p )

                                else
                                    ( Vec3.getX p, Vec3.getX p + 4 )

                            else
                                ( Vec3.getX p - 10, Vec3.getX p + 10 )

                        padY =
                            if abs (Vec3.getY n) > 0.7 then
                                if Vec3.getY n < 0 then
                                    ( Vec3.getY p - protrusion pt, Vec3.getY p + bodyDepth pt )

                                else
                                    ( Vec3.getY p - bodyDepth pt, Vec3.getY p + protrusion pt )

                            else
                                ( Vec3.getY p - 10, Vec3.getY p + 10 )

                        padZ =
                            if abs (Vec3.getZ n) > 0.7 then
                                if Vec3.getZ n < 0 then
                                    ( Vec3.getZ p - 4, Vec3.getZ p )

                                else
                                    ( Vec3.getZ p, Vec3.getZ p + 4 )

                            else
                                ( Vec3.getZ p - 10, Vec3.getZ p + 10 )
                    in
                    { minX = Tuple.first padX
                    , maxX = Tuple.second padX
                    , minY = Tuple.first padY
                    , maxY = Tuple.second padY
                    , minZ = Tuple.first padZ
                    , maxZ = Tuple.second padZ
                    }

                combine e1 e2 =
                    { minX = min e1.minX e2.minX
                    , maxX = max e1.maxX e2.maxX
                    , minY = min e1.minY e2.minY
                    , maxY = max e1.maxY e2.maxY
                    , minZ = min e1.minZ e2.minZ
                    , maxZ = max e1.maxZ e2.maxZ
                    }

                extents =
                    List.foldl (\pt acc -> combine (pointExtents pt) acc) (pointExtents first) rest
            in
            { min = vec3 extents.minX extents.minY extents.minZ
            , max = vec3 extents.maxX extents.maxY extents.maxZ
            }


{-| Whether a part has any stud (top stud) connection points. Studded parts
sit on the stud lattice; Technic parts (gears, beams, axles, pins, bushes) have
none.
-}
isStudded : PartConnectivity -> Bool
isStudded conn =
    List.any isStudPoint conn.connections


{-| Whether a part is upright: true when it has at least one up-facing stud
(normal Y < −0.7 in LDraw) or down-facing anti-stud (normal Y > 0.7) after `matrix`.
Used by build health and restud to skip stud-lattice rules for tipped parts.
-}
isUpright : PartConnectivity -> Mat4 -> Bool
isUpright conn matrix =
    List.any
        (\point ->
            let
                worldNormY =
                    Vec3.getY (transformDirection matrix point.normal)
            in
            case point.connType of
                Stud ->
                    worldNormY < -0.7

                AntiStud ->
                    worldNormY > 0.7

                _ ->
                    False
        )
        conn.connections


{-| Whether a part has anti-stud points.
-}
hasAntiStuds : PartConnectivity -> Bool
hasAntiStuds conn =
    List.any (\point -> point.connType == AntiStud) conn.connections


{-| Whether the part has a Technic point whose axis is not the stud axis
(|normal · Y| < 0.9), such as a Technic brick's horizontal pin holes (a
vertical axle hole, as in 3941 or 4589, runs along the stud axis). No longer
part of `isStudRuled`: such parts are exempt only while Technic-joined.
-}
hasOffAxisTechnicPoints : PartConnectivity -> Bool
hasOffAxisTechnicPoints conn =
    List.any
        (\point -> isTechnicType point.connType && abs (Vec3.getY point.normal) < 0.9)
        conn.connections


isTechnicType : ConnectionType -> Bool
isTechnicType connType =
    case connType of
        TechnicAxleMale _ ->
            True

        TechnicAxleFemale _ ->
            True

        TechnicPinMale _ ->
            True

        TechnicPinFemale _ ->
            True

        _ ->
            False


{-| Whether the stud lattice rules a part placed at `matrix`: it has studs or
anti-studs and it stands upright (`isUpright`). The one predicate behind the
studio's restud after a turn (`Studio.Core`), the workspace's lattice re-snap
and Health's Misaligned check, so tiles, turntable bases (3680), hinge bricks
(3937) and Technic bricks (3700) are restudded and a tipped tile is not judged.
Each caller also exempts a part that is Technic-joined to a part outside the
moved group (`Studio.Health.isTechnicJoined`): a pin or axle holds it off the
grid on purpose.
-}
isStudRuled : PartConnectivity -> Mat4 -> Bool
isStudRuled conn matrix =
    (isStudded conn || hasAntiStuds conn)
        && isUpright conn matrix


isStudPoint : ConnectionPoint -> Bool
isStudPoint point =
    case point.connType of
        Stud ->
            True

        _ ->
            False


{-| The X and Z offset a studded part's origin needs to sit on the stud lattice,
where studs are at 10 mod 20 (LDU) on both axes:

  - `10` on an axis along which the part, turned by `matrix`, has an odd number
    of studs (a 1×1 or a 1×3 must sit with its origin at ±10, a 2×4 at 0 mod 20);
  - `0` otherwise, and always for a part without stud points (Technic parts keep
    their own 20 LDU pitch, see `isStudded`).

Only the rotation of `matrix` counts: its translation is ignored. A part's stud
columns are the distinct rotated stud X (or Z) positions, so a 2 × 1 turned 90°
has its offset swapped.

    studOffset (extractPartConnectivity "3005.dat" (\_ -> Nothing)) Mat4.identity
        == { x = 10, z = 10 }

-}
studOffset : PartConnectivity -> Mat4 -> { x : Float, z : Float }
studOffset conn matrix =
    let
        origin =
            Mat4.transform matrix (vec3 0 0 0)

        antiStuds =
            conn.connections
                |> List.filter
                    (\point ->
                        point.connType == AntiStud && Vec3.getY (transformDirection matrix point.normal) > 0.7
                    )
                |> List.map (\point -> Vec3.sub (Mat4.transform matrix point.localPosition) origin)

        studs =
            conn.connections
                |> List.filter
                    (\point ->
                        point.connType == Stud && Vec3.getY (transformDirection matrix point.normal) < -0.7
                    )
                |> List.map (\point -> Vec3.sub (Mat4.transform matrix point.localPosition) origin)

        relevantPoints =
            if not (List.isEmpty antiStuds) then
                antiStuds

            else
                studs

        offsetAlong get =
            if List.isEmpty relevantPoints then
                0

            else
                let
                    hasOddMultiple =
                        relevantPoints
                            |> List.any (\v -> modBy 20 (abs (round (get v))) == 10)
                in
                if hasOddMultiple then
                    0

                else
                    10
    in
    { x = offsetAlong Vec3.getX, z = offsetAlong Vec3.getZ }


{-| Every key of `knownCatalogEntry`'s table (lower-case part numbers without
".dat"), in table order. Kept by hand next to the table: add a key here when
you add an entry there. CuratedCoverageTest checks that each key resolves, that
every curated part with an entry is listed, and that every key is curated.
Old, moved and legacy names are LDraw.MovedParts aliases, not keys.
-}
knownCatalogKeys : List String
knownCatalogKeys =
    [ "60592"
    , "3001"
    , "3002"
    , "3003"
    , "3004"
    , "3005"
    , "3006"
    , "3007"
    , "3008"
    , "3009"
    , "3010"
    , "3622"
    , "3020"
    , "3021"
    , "3022"
    , "3023b"
    , "3024"
    , "3034"
    , "3460"
    , "3666"
    , "3710"
    , "3623"
    , "3795"
    , "3794a"
    , "3794b"
    , "15573"
    , "87580"
    , "3031"
    , "3958"
    , "41539"
    , "6141"
    , "85861"
    , "32828"
    , "3062a"
    , "3062b"
    , "3700"
    , "3701"
    , "3702"
    , "3703"
    , "3894"
    , "6541"
    , "3709b"
    , "32523"
    , "32316"
    , "32524"
    , "32449"
    , "40490"
    , "32525"
    , "32009"
    , "32278"
    , "3647"
    , "10928"
    , "11955"
    , "4019"
    , "69778"
    , "94925"
    , "32498"
    , "32072"
    , "3648b"
    , "3649"
    , "32198a"
    , "32269"
    , "6589"
    , "32270"
    , "4143"
    , "3650b"
    , "3650c"
    , "18938"
    , "4716"
    , "32905"
    , "3704"
    , "4519"
    , "3705"
    , "32073"
    , "3706"
    , "44294"
    , "3707"
    , "60485"
    , "3737"
    , "3708"
    , "32062"
    , "6587"
    , "3713"
    , "6590"
    , "32123a"
    , "2780"
    , "3673"
    , "6558"
    , "32556a"
    , "43093"
    , "3749"
    , "11214"
    , "4274"
    , "89678"
    , "2711"
    , "32125"
    , "99009"
    , "99010"
    , "4085c"
    , "30374"
    , "87087"
    , "4070"
    , "4733"
    , "26604"
    , "11211"
    , "30414"
    , "32952"
    , "22885"
    , "36840"
    , "36841"
    , "99781"
    , "99780"
    , "99207"
    , "44728"
    , "99206"
    , "3070a"
    , "3070b"
    , "98138"
    , "25269"
    , "24246"
    , "39739"
    , "3069a"
    , "3069b"
    , "2412a"
    , "2412b"
    , "3068a"
    , "3068b"
    , "2431"
    , "6636"
    , "87079"
    , "3040a"
    , "3040b"
    , "3039"
    , "3038"
    , "3037"
    , "3298"
    , "54200"
    , "14417"
    , "14418"
    , "4624"
    , "3641"
    , "6014b"
    , "6015"
    , "56890"
    , "42610"
    , "50951"
    , "55982"
    , "55981"
    , "56891"
    , "56145"
    , "44309"
    , "4600"
    , "4488"
    , "24326"
    , "1846"
    , "50745"
    , "2352"
    , "3823"
    , "3829c01"
    , "3941"
    , "4032b"
    , "3811"
    , "3867"
    , "63864"
    , "60481a"
    , "35464"
    , "85984"
    , "11477"
    , "15068"
    , "93273"
    , "50950"
    , "61678"
    , "13547"
    , "41769a"
    , "41770a"
    , "3665b"
    , "3660b"
    , "3747b"
    , "24201"
    , "98283"
    , "2877"
    , "30136"
    , "4490"
    , "3659"
    , "87552"
    , "4865b"
    , "3633"
    , "4589"
    , "3942c"
    , "4740"
    , "43888"
    , "87994"
    , "3957a"
    , "61252"
    , "15070"
    , "33291"
    , "32607"
    , "2423"
    , "24866"
    , "3032"
    , "3035"
    , "3036"
    , "3030"
    , "3029"
    , "3028"
    , "3027"
    , "4477"
    , "3023bp00"
    , "4162"
    , "26603"
    , "14769"
    , "3069bp64"
    , "14719"
    , "18674"
    , "3001b"
    , "3245c"
    , "60593"
    , "59900"
    , "4286"
    , "4460b"
    , "3678b"
    , "3044b"
    , "3048b"
    , "3045"
    , "3046"
    , "30413"
    , "3455"
    , "6182"
    , "2489"
    , "35442"
    , "51739"
    , "61485"
    , "3680"
    , "4459"
    , "87083"
    , "55013"
    , "4081b"
    , "63868"
    , "2555"
    , "15712"
    , "2335"
    , "30258"
    , "6005"
    , "2654a"
    , "32028"
    , "92013"
    , "4022"
    , "4315"
    , "44570"
    , "32209"
    , "32235"
    , "32054"
    , "15100"
    , "18654"
    , "15459"
    , "32526"
    , "32527"
    , "32528"
    , "4185a"
    , "6628"
    , "2736"
    , "53585"
    , "60176"
    , "2429"
    , "2430"
    , "4275b"
    , "4276b"
    , "44301a"
    , "44302a"
    , "44568"
    , "3937"
    , "3938"
    , "3679"
    , "3742"
    , "3711"
    , "92338-f1"
    , "92338-f2"
    , "30104k01"
    , "30104k02"
    , "48729a"
    , "64644"
    , "4790"
    , "2417"
    , "3470"
    , "3471"
    , "125c01"
    , "4000"
    , "4593"
    , "60601"
    , "60602"
    , "4079"
    ]


{-| A part name as a table key: lower-case, `\` as `/`, without "parts/" and
".dat" ("Parts\\3001.DAT" -> "3001").
-}
partKey : String -> String
partKey name =
    String.toLower name
        |> String.replace "\\" "/"
        |> String.replace "parts/" ""
        |> String.replace ".dat" ""


{-| The current part a name stands for, as a key (lower-case, without ".dat"):
an old or moved name (LDraw.MovedParts, generated from brick-catalog) becomes its
final target, any other name its own key ("4265c.dat" -> "32123a",
"3001.dat" -> "3001"). The alias is followed even if a moved name had its own
table entry (`knownCatalogPart` would prefer it); none has one today.
-}
canonicalPart : String -> String
canonicalPart name =
    let
        key =
            partKey name
    in
    Dict.get key MovedParts.aliases |> Maybe.withDefault key


{-| Pre-defined connection layouts for common standard Lego parts: the table's
own entry for the name, else the entry of the part it is an alias of
(LDraw.MovedParts), with `part` naming the requested file ("4275.dat" gets
4275b's layout as part "4275.dat").
-}
knownCatalogPart : String -> Maybe PartConnectivity
knownCatalogPart name =
    let
        key =
            partKey name
    in
    case knownCatalogEntry key of
        Just conn ->
            Just conn

        Nothing ->
            Dict.get key MovedParts.aliases
                |> Maybe.andThen knownCatalogEntry
                |> Maybe.map (\conn -> { conn | part = key ++ ".dat" })


{-| The table's own entry for a name, without following LDraw.MovedParts
aliases. Use `knownCatalogPart`; this is for checks of the table itself.
-}
knownCatalogEntry : String -> Maybe PartConnectivity
knownCatalogEntry name =
    case partKey name of
        "60592" ->
            -- Window 1 x 2 x 2 without sill: 2 x 1 studs on top, 2 bricks (48 LDU) tall,
            -- with the underside anti-studs that seat it on the studs below
            Just (makeBrick 2 1 48 "60592.dat")

        "3001" ->
            -- Brick 2 x 4
            Just (makeBrick 4 2 24 "3001.dat")

        "3002" ->
            -- Brick 2 x 3
            Just (makeBrick 3 2 24 "3002.dat")

        "3003" ->
            -- Brick 2 x 2
            Just (makeBrick 2 2 24 "3003.dat")

        "3004" ->
            -- Brick 1 x 2
            Just (makeBrick 2 1 24 "3004.dat")

        "3005" ->
            -- Brick 1 x 1
            Just (makeBrick 1 1 24 "3005.dat")

        "3006" ->
            -- Brick 2 x 10
            Just (makeBrick 10 2 24 "3006.dat")

        "3007" ->
            -- Brick 2 x 8
            Just (makeBrick 8 2 24 "3007.dat")

        "3008" ->
            -- Brick 1 x 8
            Just (makeBrick 8 1 24 "3008.dat")

        "3009" ->
            -- Brick 1 x 6
            Just (makeBrick 6 1 24 "3009.dat")

        "3010" ->
            -- Brick 1 x 4
            Just (makeBrick 4 1 24 "3010.dat")

        "3622" ->
            -- Brick 1 x 3
            Just (makeBrick 3 1 24 "3622.dat")

        "3020" ->
            -- Plate 2 x 4
            Just (makeBrick 4 2 8 "3020.dat")

        "3021" ->
            -- Plate 2 x 3
            Just (makeBrick 3 2 8 "3021.dat")

        "3022" ->
            -- Plate 2 x 2
            Just (makeBrick 2 2 8 "3022.dat")

        "3023b" ->
            Just (makeBrick 2 1 8 "3023b.dat")

        "3024" ->
            -- Plate 1 x 1
            Just (makeBrick 1 1 8 "3024.dat")

        "3034" ->
            -- Plate 2 x 8
            Just (makeBrick 8 2 8 "3034.dat")

        "3460" ->
            -- Plate 1 x 8
            Just (makeBrick 8 1 8 "3460.dat")

        "3666" ->
            -- Plate 1 x 6
            Just (makeBrick 6 1 8 "3666.dat")

        "3710" ->
            -- Plate 1 x 4
            Just (makeBrick 4 1 8 "3710.dat")

        "3623" ->
            -- Plate 1 x 3
            Just (makeBrick 3 1 8 "3623.dat")

        "3795" ->
            -- Plate 2 x 6
            Just (makeBrick 6 2 8 "3795.dat")

        "3794a" ->
            Just (jumperPlate1x2WithPost "3794a.dat")

        "3794b" ->
            Just (jumperPlate1x2WithPost "3794b.dat")

        "15573" ->
            Just (makeJumperPlate1x2 "15573.dat")

        "87580" ->
            Just (makeJumperPlate2x2 "87580.dat")

        "3031" ->
            -- Plate 4 x 4
            Just (makeBrick 4 4 8 "3031.dat")

        "3958" ->
            -- Plate 6 x 6
            Just (makeBrick 6 6 8 "3958.dat")

        "41539" ->
            -- Plate 8 x 8
            Just (makeBrick 8 8 8 "41539.dat")

        "6141" ->
            -- Plate 1 x 1 Round
            Just (makeBrick 1 1 8 "6141.dat")

        "85861" ->
            -- Plate 1 x 1 Round with open stud (the hollow stud holds a bar end)
            Just (withConnections [ barHoleAt 40 (vec3 0 -4 0) (vec3 0 -1 0) ] (makeBrick 1 1 8 "85861.dat"))

        "32828" ->
            -- Plate 1 x 1 Round with Horizontal 3.2 Shaft / Bar 1L with Hollow Stud
            Just (withConnections [ barAt 20 (vec3 24 2 0) (vec3 1 0 0) ] (makeBrick 1 1 8 "32828.dat"))

        "3062a" ->
            -- Brick 1 x 1 Round
            Just (makeBrick 1 1 24 "3062a.dat")

        "3062b" ->
            -- Brick 1 x 1 Round with open stud (the hollow stud holds a bar end)
            Just (withConnections [ barHoleAt 40 (vec3 0 -4 0) (vec3 0 -1 0) ] (makeBrick 1 1 24 "3062b.dat"))

        "3700" ->
            Just (makeTechnicBrick 2 "3700.dat")

        "3701" ->
            Just (makeTechnicBrick 4 "3701.dat")

        "3702" ->
            Just (makeTechnicBrick 8 "3702.dat")

        "3703" ->
            Just (makeTechnicBrick 16 "3703.dat")

        "3894" ->
            Just (makeTechnicBrick 6 "3894.dat")

        "6541" ->
            Just
                { part = "6541.dat"
                , connections =
                    [ studAt 1 (vec3 0 0 0)
                    , antiStudAt 100 (vec3 0 24 0)
                    , { id = 200
                      , connType = TechnicPinFemale { length = 20.0 }
                      , localPosition = vec3 0 10 0
                      , normal = vec3 0 0 1
                      , tangent = vec3 1 0 0
                      }
                    , { id = 201
                      , connType = TechnicPinFemale { length = 20.0 }
                      , localPosition = vec3 0 10 10
                      , normal = vec3 0 0 1
                      , tangent = vec3 1 0 0
                      }
                    , { id = 202
                      , connType = TechnicPinFemale { length = 20.0 }
                      , localPosition = vec3 0 10 -10
                      , normal = vec3 0 0 -1
                      , tangent = vec3 1 0 0
                      }
                    ]
                , boundingBoxes =
                    [ { min = vec3 -10 -4 -10, max = vec3 10 24 10 } ]
                }

        "3709b" ->
            let
                base =
                    makeBrick 4 2 8 "3709b.dat"

                pinHoles =
                    [ -20.0, 0.0, 20.0 ]
                        |> List.indexedMap
                            (\i x ->
                                let
                                    baseId =
                                        200 + i * 3
                                in
                                [ { id = baseId
                                  , connType = TechnicPinFemale { length = 8.0 }
                                  , localPosition = vec3 x 4 0
                                  , normal = vec3 0 1 0
                                  , tangent = vec3 1 0 0
                                  }
                                , { id = baseId + 1
                                  , connType = TechnicPinFemale { length = 8.0 }
                                  , localPosition = vec3 x 0 0
                                  , normal = vec3 0 -1 0
                                  , tangent = vec3 1 0 0
                                  }
                                , { id = baseId + 2
                                  , connType = TechnicPinFemale { length = 8.0 }
                                  , localPosition = vec3 x 8 0
                                  , normal = vec3 0 1 0
                                  , tangent = vec3 1 0 0
                                  }
                                ]
                            )
                        |> List.concat
            in
            Just { base | connections = base.connections ++ pinHoles }

        "32523" ->
            Just (makeLiftarm 3 "32523.dat")

        "32316" ->
            Just (makeLiftarm 5 "32316.dat")

        "32524" ->
            Just (makeLiftarm 7 "32524.dat")

        "32449" ->
            -- Technic liftarm thin 1 x 4 (Y ±5): axle holes at z ±30, pin holes
            -- at z ±10, all along Y
            let
                hole i t z =
                    [ technicAt (i * 3 + 1) t (vec3 0 0 z) (vec3 0 1 0)
                    , technicAt (i * 3 + 2) t (vec3 0 5 z) (vec3 0 1 0)
                    , technicAt (i * 3 + 3) t (vec3 0 -5 z) (vec3 0 -1 0)
                    ]
            in
            Just
                { part = "32449.dat"
                , connections =
                    List.concat
                        [ hole 0 (TechnicAxleFemale { length = 10 }) -30
                        , hole 1 (TechnicPinFemale { length = 10 }) -10
                        , hole 2 (TechnicPinFemale { length = 10 }) 10
                        , hole 3 (TechnicAxleFemale { length = 10 }) 30
                        ]
                , boundingBoxes = [ boxOf -10 -5 -40 10 5 40 ]
                }

        "40490" ->
            Just (makeLiftarm 9 "40490.dat")

        "32525" ->
            Just (makeLiftarm 11 "32525.dat")

        "32009" ->
            -- Technic liftarm 3 x 7 bent 45 double: the long arm along Z (axle
            -- hole at z −160, pin holes z −140..−40), a 45° bend, and the short arm
            -- along X (pin holes x 40, 60, axle hole x 80); all holes along Y. The
            -- oblong slot in the bend is not modelled. Boxes: long arm, short arm,
            -- two boxes over the bend.
            let
                hole i t ( x, z ) =
                    [ technicAt (i * 3 + 1) t (vec3 x 0 z) (vec3 0 1 0)
                    , technicAt (i * 3 + 2) t (vec3 x 10 z) (vec3 0 1 0)
                    , technicAt (i * 3 + 3) t (vec3 x -10 z) (vec3 0 -1 0)
                    ]

                pinHole =
                    TechnicPinFemale { length = 20 }

                axleHole =
                    TechnicAxleFemale { length = 20 }
            in
            Just
                { part = "32009.dat"
                , connections =
                    List.concat
                        (hole 0 axleHole ( 0, -160 )
                            :: List.indexedMap (\i z -> hole (i + 1) pinHole ( 0, z )) [ -140, -120, -100, -80, -60, -40 ]
                            ++ [ hole 7 pinHole ( 40, 0 ), hole 8 pinHole ( 60, 0 ), hole 9 axleHole ( 80, 0 ) ]
                        )
                , boundingBoxes =
                    [ boxOf -10 -10 -170 10 10 -30
                    , boxOf 30 -10 -10 90 10 10
                    , boxOf 4 -10 -36 24 10 -16
                    , boxOf 16 -10 -24 36 10 -4
                    ]
                }

        "32278" ->
            Just (makeLiftarm 15 "32278.dat")

        "3647" ->
            Just (makeGear 10.0 20.0 "3647.dat")

        "10928" ->
            Just (makeGear 10.0 20.0 "10928.dat")

        "11955" ->
            Just (makeGear 10.0 20.0 "11955.dat")

        "4019" ->
            Just (makeGear 20.0 20.0 "4019.dat")

        "69778" ->
            Just (makeGear 15.0 20.0 "69778.dat")

        "94925" ->
            -- Gear 16 tooth reinforced: one axle hole, body z ±10 (box at the pitch radius).
            Just (makeGear 20.0 20.0 "94925.dat")

        "32498" ->
            -- Gear 36 tooth double bevel: centre axle hole, axle holes at (0, ±20)
            -- and pin holes at (±20, 0), all along z (checked against the geometry).
            let
                base =
                    makeGear 45.0 20.0 "32498.dat"

                extraAxleHoles =
                    [ ( 0, 20 ), ( 0, -20 ) ]
                        |> List.indexedMap (\i ( x, y ) -> makeAxleHolePoints (10 + i * 3) 10.0 (vec3 x y 0))
                        |> List.concat
            in
            Just { base | connections = base.connections ++ extraAxleHoles ++ makeGearPinHoles 30 [ ( 20, 0 ), ( -20, 0 ) ] }

        "32072" ->
            -- Knob wheel: four knobs at radius 22 (tips at 30), z ±10. It meshes only
            -- with another knob wheel on a crossing axle (Gear.Detect); the box stays
            -- at the knob radius like other gears' pitch-radius boxes.
            Just (makeGear 22.0 20.0 "32072.dat")

        "3648b" ->
            let
                base =
                    makeGear 30.0 20.0 "3648b.dat"

                pinHoles =
                    makeGearPinHoles 10
                        [ ( 10, 10 )
                        , ( -10, 10 )
                        , ( -10, -10 )
                        , ( 10, -10 )
                        ]
            in
            Just { base | connections = base.connections ++ pinHoles }

        "3649" ->
            let
                base =
                    makeGear 50.0 20.0 "3649.dat"

                extraHoles =
                    [ ( 0, 20 )
                    , ( 0, -20 )
                    , ( 20, 0 )
                    , ( -20, 0 )
                    ]
                        |> List.indexedMap
                            (\i ( x, y ) ->
                                makeAxleHolePoints (10 + i * 3) 10.0 (vec3 x y 0)
                            )
                        |> List.concat

                pinHoles =
                    makeGearPinHoles 30
                        [ ( 10, 10 )
                        , ( -10, 10 )
                        , ( -10, -10 )
                        , ( 10, -10 )
                        , ( 10, 30 )
                        , ( -10, 30 )
                        , ( 10, -30 )
                        , ( -10, -30 )
                        , ( 30, 10 )
                        , ( -30, 10 )
                        , ( 30, -10 )
                        , ( -30, -10 )
                        ]
            in
            Just { base | connections = base.connections ++ extraHoles ++ pinHoles }

        "32198a" ->
            -- Bevel gear 20: body z −7..3
            Just (makeGearSpan 25.0 { zMin = -7, zMax = 3 } { zMin = -7, zMax = 3 } "32198a.dat")

        "32269" ->
            Just (makeGear 25.0 20.0 "32269.dat")

        "6589" ->
            -- Body z -3..7 with the teeth at z 0..7 (they face +z).
            Just (makeGearSpan 15.0 { zMin = -3.0, zMax = 7.0 } { zMin = 0.0, zMax = 7.0 } "6589.dat")

        "32270" ->
            Just (makeGear 15.0 20.0 "32270.dat")

        "4143" ->
            -- Body z -4..3 with the teeth at z -4..0 (they face -z).
            Just (makeGearSpan 17.5 { zMin = -4.0, zMax = 3.0 } { zMin = -4.0, zMax = 0.0 } "4143.dat")

        "3650b" ->
            -- Gear 24 crown: hub z −8..12
            Just (makeGearSpan 30.0 { zMin = -8, zMax = 12 } { zMin = -8, zMax = 12 } "3650b.dat")

        "3650c" ->
            -- Gear 24 crown: hub z −8..12
            Just (makeGearSpan 30.0 { zMin = -8, zMax = 12 } { zMin = -8, zMax = 12 } "3650c.dat")

        "18938" ->
            -- Technic turntable 60 top: six one-sided pin holes along X in the two
            -- side lugs, centred at x ±40 (x 30..50), y −20, z −20 / 0 / 20; each
            -- hole has its centre and an entrance at each end (the makeTechnicBrick
            -- triple)
            let
                hole i ( x, z ) =
                    let
                        s =
                            if x > 0 then
                                1

                            else
                                -1
                    in
                    [ technicAt (i * 3 + 1) (TechnicPinFemale { length = 20 }) (vec3 x -20 z) (vec3 s 0 0)
                    , technicAt (i * 3 + 2) (TechnicPinFemale { length = 20 }) (vec3 (x + 10 * s) -20 z) (vec3 s 0 0)
                    , technicAt (i * 3 + 3) (TechnicPinFemale { length = 20 }) (vec3 (x - 10 * s) -20 z) (vec3 -s 0 0)
                    ]
            in
            Just
                { part = "18938.dat"
                , connections =
                    -- the turntable pivot about Y at the origin (its base 18939 is not
                    -- curated; the point is harmless until it is)
                    hingeAt 60 (TurntableTop Technic60) (vec3 0 0 0) (vec3 0 1 0) (vec3 1 0 0)
                        :: List.concat
                            (List.indexedMap hole
                                [ ( 40, -20 ), ( 40, 0 ), ( 40, 20 ), ( -40, -20 ), ( -40, 0 ), ( -40, 20 ) ]
                            )
                , boundingBoxes = [ boxOf -77 -30 -77 77 10 77 ]
                }

        "4716" ->
            Just (makeGear 10.0 40.0 "4716.dat")

        "32905" ->
            Just (makeGear 10.0 40.0 "32905.dat")

        "3704" ->
            Just (makeAxle 2 "3704.dat")

        "4519" ->
            Just (makeAxle 3 "4519.dat")

        "3705" ->
            Just (makeAxle 4 "3705.dat")

        "32073" ->
            Just (makeAxle 5 "32073.dat")

        "3706" ->
            Just (makeAxle 6 "3706.dat")

        "44294" ->
            Just (makeAxle 7 "44294.dat")

        "3707" ->
            Just (makeAxle 8 "3707.dat")

        "60485" ->
            Just (makeAxle 9 "60485.dat")

        "3737" ->
            Just (makeAxle 10 "3737.dat")

        "3708" ->
            Just (makeAxle 12 "3708.dat")

        "32062" ->
            Just (makeAxle 2 "32062.dat")

        "6587" ->
            -- Technic Axle 3 with Stud
            Just
                { part = "6587.dat"
                , connections =
                    [ { id = 1
                      , connType = TechnicAxleMale { length = 60.0 }
                      , localPosition = vec3 -20 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 2
                      , connType = TechnicAxleMale { length = 60.0 }
                      , localPosition = vec3 0 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 3
                      , connType = TechnicAxleMale { length = 60.0 }
                      , localPosition = vec3 20 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 4
                      , connType = Stud
                      , localPosition = vec3 30 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
                , boundingBoxes =
                    -- the stud's collar is ±8 across; the box ends at the stud's tip
                    [ boxOf -30 -8 -8 34 8 8 ]
                }

        "3713" ->
            Just (makeGear 9.0 20.0 "3713.dat")

        "6590" ->
            Just (makeGear 9.0 20.0 "6590.dat")

        "32123a" ->
            Just (makeGear 9.0 10.0 "32123a.dat")

        "2780" ->
            -- Technic Pin with Friction
            Just (makeTechnicPin 10.0 True "2780.dat")

        "3673" ->
            -- Technic Pin without Friction (2L)
            Just (makeTechnicPin 10.0 False "3673.dat")

        "6558" ->
            -- Technic Pin 3L with Friction Ridges
            Just (makeTechnicPin 15.0 True "6558.dat")

        "32556a" ->
            Just (makeTechnicPin 15.0 False "32556a.dat")

        "43093" ->
            -- Technic Axle 1L with Pin with Friction
            Just
                { part = "43093.dat"
                , connections =
                    [ { id = 1
                      , connType = TechnicPinMale { length = 20.0, friction = True }
                      , localPosition = vec3 -10 0 0
                      , normal = vec3 -1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 2
                      , connType = TechnicAxleMale { length = 20.0 }
                      , localPosition = vec3 10 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
                , boundingBoxes =
                    [ { min = vec3 -20 -8 -8, max = vec3 20 8 8 } ]
                }

        "3749" ->
            -- Technic Axle 1L with Pin without Friction
            Just
                { part = "3749.dat"
                , connections =
                    [ { id = 1
                      , connType = TechnicPinMale { length = 20.0, friction = False }
                      , localPosition = vec3 -10 0 0
                      , normal = vec3 -1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 2
                      , connType = TechnicAxleMale { length = 20.0 }
                      , localPosition = vec3 10 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
                , boundingBoxes =
                    [ { min = vec3 -20 -8 -8, max = vec3 20 8 8 } ]
                }

        "11214" ->
            -- Technic Axle Pin Long with Friction with 2L Pin
            Just
                { part = "11214.dat"
                , connections =
                    [ { id = 1
                      , connType = TechnicPinMale { length = 40.0, friction = True }
                      , localPosition = vec3 -20 0 0
                      , normal = vec3 -1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 2
                      , connType = TechnicAxleMale { length = 20.0 }
                      , localPosition = vec3 20 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
                , boundingBoxes =
                    [ boxOf -30 -8 -8 30 8 8 ]
                }

        "4274" ->
            -- Technic Pin 1/2 with Stud: plain pin (connect.dat, no friction ridges); the pin runs x −20..0
            Just
                { part = "4274.dat"
                , connections =
                    [ { id = 1
                      , connType = TechnicPinMale { length = 20.0, friction = False }
                      , localPosition = vec3 -10 0 0
                      , normal = vec3 -1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 2
                      , connType = Stud
                      , localPosition = vec3 0 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
                , boundingBoxes =
                    [ boxOf -20 -8 -8 4 8 8 ]
                }

        "89678" ->
            -- Technic Pin 1/2 with Friction; the pin runs x −20..0
            Just
                { part = "89678.dat"
                , connections =
                    [ { id = 1
                      , connType = TechnicPinMale { length = 20.0, friction = True }
                      , localPosition = vec3 -10 0 0
                      , normal = vec3 -1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 2
                      , connType = Stud
                      , localPosition = vec3 0 0 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
                , boundingBoxes =
                    [ boxOf -20 -8 -8 4 8 8 ]
                }

        "2711" ->
            -- Technic Rotor 2 Blade with 2 Studs
            Just
                { part = "2711.dat"
                , connections =
                    [ studAt 1 (vec3 20 0 0)
                    , studAt 2 (vec3 -20 0 0)
                    , antiStudAt 100 (vec3 20 8 0)
                    , antiStudAt 101 (vec3 -20 8 0)
                    , { id = 200
                      , connType = TechnicAxleFemale { length = 8.0 }
                      , localPosition = vec3 0 4 0
                      , normal = vec3 0 1 0
                      , tangent = vec3 1 0 0
                      }
                    , { id = 201
                      , connType = TechnicAxleFemale { length = 8.0 }
                      , localPosition = vec3 0 0 0
                      , normal = vec3 0 -1 0
                      , tangent = vec3 1 0 0
                      }
                    , { id = 202
                      , connType = TechnicAxleFemale { length = 8.0 }
                      , localPosition = vec3 0 8 0
                      , normal = vec3 0 1 0
                      , tangent = vec3 1 0 0
                      }
                    ]
                , boundingBoxes =
                    [ { min = vec3 -50 -4 -10, max = vec3 50 8 10 } ]
                }

        "32125" ->
            -- Technic Rotor 3 Blade Small
            Just
                { part = "32125.dat"
                , connections =
                    -- two studs per blade at 20 and 40 LDU from the hub; the
                    -- underside posts sit between them (30 LDU)
                    [ studAt 1 (vec3 0 0 20)
                    , studAt 2 (vec3 0 0 40)
                    , studAt 3 (vec3 17.32 0 -10)
                    , studAt 4 (vec3 34.64 0 -20)
                    , studAt 5 (vec3 -17.32 0 -10)
                    , studAt 6 (vec3 -34.64 0 -20)
                    , antiStudAt 100 (vec3 0 8 20)
                    , antiStudAt 101 (vec3 0 8 40)
                    , antiStudAt 102 (vec3 17.32 8 -10)
                    , antiStudAt 103 (vec3 34.64 8 -20)
                    , antiStudAt 104 (vec3 -17.32 8 -10)
                    , antiStudAt 105 (vec3 -34.64 8 -20)
                    , { id = 200
                      , connType = TechnicAxleFemale { length = 8.0 }
                      , localPosition = vec3 0 4 0
                      , normal = vec3 0 1 0
                      , tangent = vec3 1 0 0
                      }
                    , { id = 201
                      , connType = TechnicAxleFemale { length = 8.0 }
                      , localPosition = vec3 0 0 0
                      , normal = vec3 0 -1 0
                      , tangent = vec3 1 0 0
                      }
                    , { id = 202
                      , connType = TechnicAxleFemale { length = 8.0 }
                      , localPosition = vec3 0 8 0
                      , normal = vec3 0 1 0
                      , tangent = vec3 1 0 0
                      }
                    ]
                , boundingBoxes =
                    [ boxOf -45 -4 -30 45 8 50 ]
                }

        "99009" ->
            -- Technic Turntable 28 Tooth Bottom
            let
                pinHoles =
                    makeGearPinHoles 1
                        [ ( 20, 20 )
                        , ( -20, 20 )
                        ]
            in
            Just
                { part = "99009.dat"
                , connections =
                    -- the top (99010) turns on it about Y; mated halves share an origin
                    hingeAt 60 (TurntableBase Technic28) (vec3 0 0 0) (vec3 0 -1 0) (vec3 1 0 0) :: pinHoles
                , boundingBoxes =
                    -- the geometry's faces (no teeth at the bottom)
                    [ boxOf -29 -4 -27 29 29 27 ]
                }

        "99010" ->
            -- Technic Turntable 28 Tooth Top
            let
                pinHoles =
                    makeGearPinHoles 1
                        [ ( 20, -20 )
                        , ( -20, -20 )
                        ]
            in
            Just
                { part = "99010.dat"
                , connections = hingeAt 60 (TurntableTop Technic28) (vec3 0 0 0) (vec3 0 1 0) (vec3 1 0 0) :: pinHoles
                , boundingBoxes =
                    -- pitch radius across, the geometry's Y extent (Health exempts
                    -- the 99009 / 99010 pair)
                    [ boxOf -35 -29 -35 35 10 35 ]
                }

        "4085c" ->
            Just (makeClipPlate "4085c.dat")

        "30374" ->
            -- Bar 4L
            Just (makeBar 4 "30374.dat")

        "87087" ->
            -- Brick 1 x 1 with Stud on 1 Side (SNOT): the side stud faces -Z
            Just (makeBrick 1 1 24 "87087.dat" |> withSideStuds [ ( vec3 0 10 -10, vec3 0 0 -1 ) ])

        "4070" ->
            -- Brick 1 x 1 with Headlight: the side stud sits recessed, its base at Z = -6,
            -- and the rear face has an anti-stud cavity at Z = 10
            let
                base =
                    makeBrick 1 1 24 "4070.dat"
                        |> withSideStuds [ ( vec3 0 10 -6, vec3 0 0 -1 ) ]

                rearAntiStud =
                    { id = 101
                    , connType = AntiStud
                    , localPosition = vec3 0 10 10
                    , normal = vec3 0 0 1
                    , tangent = vec3 0 1 0
                    }
            in
            Just { base | connections = rearAntiStud :: base.connections }

        "4733" ->
            -- Brick 1 x 1 with Studs on 4 Sides (Travis brick)
            Just
                (makeBrick 1 1 24 "4733.dat"
                    |> withSideStuds
                        [ ( vec3 0 10 -10, vec3 0 0 -1 )
                        , ( vec3 10 10 0, vec3 1 0 0 )
                        , ( vec3 0 10 10, vec3 0 0 1 )
                        , ( vec3 -10 10 0, vec3 -1 0 0 )
                        ]
                )

        "26604" ->
            -- Brick 1 x 1 with Studs on Two Adjacent Sides
            Just
                (makeBrick 1 1 24 "26604.dat"
                    |> withSideStuds [ ( vec3 0 10 -10, vec3 0 0 -1 ), ( vec3 10 10 0, vec3 1 0 0 ) ]
                )

        "11211" ->
            -- Brick 1 x 2 with Two Studs on One Side
            Just
                (makeBrick 2 1 24 "11211.dat"
                    |> withSideStuds [ ( vec3 -10 10 -10, vec3 0 0 -1 ), ( vec3 10 10 -10, vec3 0 0 -1 ) ]
                )

        "30414" ->
            -- Brick 1 x 4 with Studs on Side
            Just
                (makeBrick 4 1 24 "30414.dat"
                    |> withSideStuds (List.map (\x -> ( vec3 x 10 -10, vec3 0 0 -1 )) [ -30, -10, 10, 30 ])
                )

        "32952" ->
            -- Brick 1 x 1 x 1 2/3 with Studs on 1 Side: two side studs, one above the other
            Just
                (makeBrick 1 1 40 "32952.dat"
                    |> withSideStuds [ ( vec3 0 10 -10, vec3 0 0 -1 ), ( vec3 0 30 -10, vec3 0 0 -1 ) ]
                )

        "22885" ->
            -- Brick 1 x 2 x 1 2/3 with Studs on 1 Side: a 2 x 2 grid of side studs
            Just
                (makeBrick 2 1 40 "22885.dat"
                    |> withSideStuds
                        (List.concatMap (\x -> [ ( vec3 x 10 -10, vec3 0 0 -1 ), ( vec3 x 30 -10, vec3 0 0 -1 ) ]) [ -10, 10 ])
                )

        "36840" ->
            -- Bracket 1 x 1 - 1 x 1 Up: 1 x 1 plate with upward vertical plate
            Just
                (makeBracket 1
                    "36840.dat"
                    { minY = -12, maxY = 8 }
                    [ ( vec3 0 -2 -14, vec3 0 0 -1 ) ]
                )

        "36841" ->
            -- Bracket 1 x 1 - 1 x 1 Down: 1 x 1 plate with downward vertical plate
            Just
                (makeBracket 1
                    "36841.dat"
                    { minY = -4, maxY = 20 }
                    [ ( vec3 0 10 -14, vec3 0 0 -1 ) ]
                )

        "99781" ->
            -- Bracket 1 x 2 - 1 x 2 Down: a 1 x 2 plate with a vertical plate hanging
            -- below its front edge (Z -14 to -10), whose studs face -Z
            Just
                (makeBracket 2
                    "99781.dat"
                    { minY = -4, maxY = 20 }
                    [ ( vec3 -10 10 -14, vec3 0 0 -1 ), ( vec3 10 10 -14, vec3 0 0 -1 ) ]
                )

        "99780" ->
            -- Bracket 1 x 2 - 1 x 2 Up: the vertical plate rises above the front edge
            Just
                (makeBracket 2
                    "99780.dat"
                    { minY = -12, maxY = 8 }
                    [ ( vec3 -10 -2 -14, vec3 0 0 -1 ), ( vec3 10 -2 -14, vec3 0 0 -1 ) ]
                )

        "99207" ->
            -- Bracket 1 x 2 - 2 x 2 Up: a taller vertical plate with two rows of studs
            Just
                (makeBracket 2
                    "99207.dat"
                    { minY = -32, maxY = 8 }
                    (List.concatMap (\y -> [ ( vec3 -10 y -14, vec3 0 0 -1 ), ( vec3 10 y -14, vec3 0 0 -1 ) ]) [ -2, -22 ])
                )

        "44728" ->
            -- Bracket 1 x 2 - 2 x 2 Down: 1 x 2 plate with taller downward vertical plate
            Just
                (makeBracket 2
                    "44728.dat"
                    { minY = -4, maxY = 40 }
                    (List.concatMap (\y -> [ ( vec3 -10 y -14, vec3 0 0 -1 ), ( vec3 10 y -14, vec3 0 0 -1 ) ]) [ 10, 30 ])
                )

        "99206" ->
            -- Plate 2 x 2 x 2/3 with Two Studs On Side and Two Raised: the raised
            -- front row at Y = 0, the rear row at Y = 8, the side studs facing -Z, and
            -- a 2 x 2 bottom (Z -10 to 30) 16 LDU down
            Just
                { part = "99206.dat"
                , connections =
                    [ studAt 1 (vec3 -10 0 0)
                    , studAt 2 (vec3 10 0 0)
                    , studAt 3 (vec3 -10 8 20)
                    , studAt 4 (vec3 10 8 20)
                    ]
                        ++ List.indexedMap (\i ( x, z ) -> antiStudAt (100 + i) (vec3 x 16 z))
                            [ ( -10, 0 ), ( 10, 0 ), ( -10, 20 ), ( 10, 20 ) ]
                        ++ sideStudPoints [ ( vec3 -10 6 -10, vec3 0 0 -1 ), ( vec3 10 6 -10, vec3 0 0 -1 ) ]
                , boundingBoxes = [ { min = vec3 -20 -4 -10, max = vec3 20 16 30 } ]
                }

        "3070a" ->
            Just (makeTile 1 1 "3070a.dat")

        "3070b" ->
            -- Tile 1 x 1 with Groove
            Just (makeTile 1 1 "3070b.dat")

        "98138" ->
            -- Tile 1 x 1 Round
            Just (makeTile 1 1 "98138.dat")

        "25269" ->
            -- Tile 1 x 1 Round Quarter
            Just (makeTile 1 1 "25269.dat")

        "24246" ->
            -- Tile 1 x 1 with Rounded End
            Just (makeTile 1 1 "24246.dat")

        "39739" ->
            -- Tile 1 x 1 Heart: the lobes reach −13 on X and +13 on Z
            let
                t =
                    makeTile 1 1 "39739.dat"
            in
            Just { t | boundingBoxes = [ boxOf -13 0 -10.1 10.1 8 13 ] }

        "3069a" ->
            Just (makeTile 2 1 "3069a.dat")

        "3069b" ->
            -- Tile 1 x 2 with Groove
            Just (makeTile 2 1 "3069b.dat")

        "2412a" ->
            Just (makeTile 2 1 "2412a.dat")

        "2412b" ->
            -- Tile 1 x 2 Grille with Groove
            Just (makeTile 2 1 "2412b.dat")

        "3068a" ->
            Just (makeTile 2 2 "3068a.dat")

        "3068b" ->
            -- Tile 2 x 2 with Groove
            Just (makeTile 2 2 "3068b.dat")

        "2431" ->
            -- Tile 1 x 4 with Groove
            Just (makeTile 4 1 "2431.dat")

        "6636" ->
            -- Tile 1 x 6
            Just (makeTile 6 1 "6636.dat")

        "87079" ->
            -- Tile 2 x 4 with Groove
            Just (makeTile 4 2 "87079.dat")

        "3040a" ->
            Just (makeSlope 1 2 24 "3040a.dat")

        "3040b" ->
            Just (makeSlope 1 2 24 "3040b.dat")

        "3039" ->
            -- Slope Brick 45 2 x 2
            Just (makeSlope 2 2 24 "3039.dat")

        "3038" ->
            -- Slope Brick 45 2 x 3
            Just (makeSlope 3 2 24 "3038.dat")

        "3037" ->
            -- Slope Brick 45 2 x 4
            Just (makeSlope 4 2 24 "3037.dat")

        "3298" ->
            -- Slope Brick 33 3 x 2
            Just (makeSlope 2 3 24 "3298.dat")

        "54200" ->
            -- Slope Brick 31 1 x 1 x 2/3 (cheese slope)
            Just
                { part = "54200.dat"
                , connections = [ antiStudAt 100 (vec3 0 0 0) ]
                , boundingBoxes = [ { min = vec3 -10 -16 -10, max = vec3 10 0 10 } ]
                }

        "14417" ->
            -- Plate 1 x 2 with Ball
            let
                base =
                    makeBrick 2 1 8 "14417.dat"

                ball =
                    { id = 50
                    , connType = BallMale Joint8
                    , localPosition = vec3 0 4 -20
                    , normal = vec3 0 0 -1
                    , tangent = vec3 1 0 0
                    }
            in
            Just { base | connections = ball :: base.connections }

        "14418" ->
            -- Plate 1 x 2 with Ball Socket
            let
                base =
                    makeBrick 2 1 8 "14418.dat"

                -- joint8socket1 at (30, 4, 0): the ball centre, opening toward +X
                socket =
                    { id = 50
                    , connType = BallSocketFemale Joint8
                    , localPosition = vec3 30 4 0
                    , normal = vec3 1 0 0
                    , tangent = vec3 0 1 0
                    }
            in
            Just { base | connections = socket :: base.connections }

        -- Wheels and tyres, measured from the LDraw geometry: rim radius and Z span,
        -- the hub hole where the geometry has one, and each tyre's bore = the
        -- radius of the rims it fits (its inner lip grips the rim's groove).
        "4624" ->
            -- Wheel-pin hole r4 at z -2..8, open toward +Z (closed at z -5)
            Just (wheelRim 10 -8 8 16 [ technicAt 1 (TechnicPinFemale { length = 10 }) (vec3 0 0 3) (vec3 0 0 1) ] "4624.dat")

        "3641" ->
            Just (makeTire 16.0 18.0 10.0 16.0 "3641.dat")

        "6014b" ->
            Just (rim6014 "6014b.dat")

        "6015" ->
            Just (makeTire 28.0 25.0 13.0 27.0 "6015.dat")

        "56890" ->
            Just (makeTire 28.0 30.0 13.0 27.0 "56890.dat")

        "42610" ->
            -- r6 pin hole through the hub, z -8..8
            Just (wheelRim 14 -10 10 27 [ technicAt 1 (TechnicPinFemale { length = 16 }) (vec3 0 0 0) (vec3 0 0 1) ] "42610.dat")

        "50951" ->
            Just (makeTire 16.0 19.0 14.0 27.0 "50951.dat")

        "55982" ->
            -- Axle hole z 0..20
            Just (wheelRim 21 -17 20 42 (makeAxleHolePoints 1 10.0 (vec3 0 0 10)) "55982.dat")

        "55981" ->
            -- The LDraw file ("Needs Work") draws no hub hole; the pin hole is kept
            Just (wheelRim 21 -20 20 42 [ technicAt 1 (TechnicPinFemale { length = 21 }) (vec3 0 0 -10) (vec3 0 0 1) ] "55981.dat")

        "56891" ->
            Just (spanZ -28 17 (makeTire 45.0 46.0 21.0 42.0 "56891.dat"))

        "56145" ->
            -- Axle hole z -20..0 (axl3hole); the geometry has no pin holes
            Just (wheelRim 38 -25 25 75 (makeAxleHolePoints 1 10.0 (vec3 0 0 -10)) "56145.dat")

        "44309" ->
            Just (makeTire 54.0 54.0 38.0 75.0 "44309.dat")

        "4600" ->
            let
                base =
                    makeBrick 2 2 8 "4600.dat"

                wheelPins =
                    [ { id = 50
                      , connType = TechnicPinMale { length = 12.0, friction = False }
                      , localPosition = vec3 28 5 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 51
                      , connType = TechnicPinMale { length = 12.0, friction = False }
                      , localPosition = vec3 -28 5 0
                      , normal = vec3 -1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
            in
            Just
                { part = "4600.dat"
                , connections = base.connections ++ wheelPins
                , boundingBoxes = [ { min = vec3 -20 -4 -20, max = vec3 20 8 20 } ]
                }

        "4488" ->
            Just
                { part = "4488.dat"
                , connections =
                    [ studAt 1 (vec3 -10 0 -10)
                    , studAt 2 (vec3 10 0 -10)
                    , studAt 3 (vec3 -10 0 10)
                    , studAt 4 (vec3 10 0 10)
                    , antiStudAt 10 (vec3 -10 8 -10)
                    , antiStudAt 11 (vec3 -10 8 10)
                    , antiStudAt 12 (vec3 10 16 -10)
                    , antiStudAt 13 (vec3 10 16 10)
                    , { id = 50
                      , connType = TechnicPinMale { length = 12.0, friction = False }
                      , localPosition = vec3 28 5 0
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
                , boundingBoxes = [ { min = vec3 -20 -4 -20, max = vec3 20 16 20 } ]
                }

        "24326" ->
            Just
                { part = "24326.dat"
                , connections =
                    [ studAt 1 (vec3 -10 0 -30)
                    , studAt 2 (vec3 10 0 -30)
                    , studAt 3 (vec3 -10 0 30)
                    , studAt 4 (vec3 10 0 30)
                    , studAt 5 (vec3 -10 8 -10)
                    , studAt 6 (vec3 10 8 -10)
                    , studAt 7 (vec3 -10 8 10)
                    , studAt 8 (vec3 10 8 10)
                    , antiStudAt 10 (vec3 -10 16 -30)
                    , antiStudAt 11 (vec3 10 16 -30)
                    , antiStudAt 12 (vec3 -10 16 30)
                    , antiStudAt 13 (vec3 10 16 30)
                    , antiStudAt 14 (vec3 -10 16 -10)
                    , antiStudAt 15 (vec3 10 16 -10)
                    , antiStudAt 16 (vec3 -10 16 10)
                    , antiStudAt 17 (vec3 10 16 10)
                    , { id = 50
                      , connType = TechnicPinMale { length = 12.0, friction = False }
                      , localPosition = vec3 38 5 20
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 51
                      , connType = TechnicPinMale { length = 12.0, friction = False }
                      , localPosition = vec3 38 5 -20
                      , normal = vec3 1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 52
                      , connType = TechnicPinMale { length = 12.0, friction = False }
                      , localPosition = vec3 -38 5 20
                      , normal = vec3 -1 0 0
                      , tangent = vec3 0 1 0
                      }
                    , { id = 53
                      , connType = TechnicPinMale { length = 12.0, friction = False }
                      , localPosition = vec3 -38 5 -20
                      , normal = vec3 -1 0 0
                      , tangent = vec3 0 1 0
                      }
                    ]
                , boundingBoxes = [ { min = vec3 -30 -4 -40, max = vec3 30 16 40 } ]
                }

        "1846" ->
            -- Car mudguard 4 x 3 x 1.667: centre 1 x 2 block (studs at Y 0, stud3
            -- post at (0, 32, 0) so anti-studs only beside it), side steps x ±20..40
            -- Y 20..40 with studs at Y 24 (no tubes under them), arch z -50..-10
            -- (top slab Y 0..8, legs |x| 32..40 down to Y 40). Lowest level first.
            Just
                (makePart "1846.dat"
                    [ vec3 -10 0 0, vec3 10 0 0, vec3 -30 24 0, vec3 30 24 0 ]
                    [ vec3 -10 32 0, vec3 10 32 0 ]
                    [ boxOf -40 20 -10 -20 40 10
                    , boxOf 20 20 -10 40 40 10
                    , boxOf -20 -4 -10 20 32 10
                    , boxOf -40 0 -50 40 8 -10
                    , boxOf -40 8 -50 -32 40 -10
                    , boxOf 32 8 -50 40 40 -10
                    ]
                )

        "50745" ->
            -- Car mudguard 4 x 2.5 x 2: 2 x 2 stud block (x, z ±20, Y 0..24, stud3
            -- post at (0, 24, 10) so anti-studs only beside it) and an arch wall at
            -- z -28..-20 (centre (0, 29), crown Y -8..1, legs |x| 28..40 to Y 40).
            -- Lowest level first.
            Just
                (makePart "50745.dat"
                    grid2x2Studs
                    [ vec3 -10 24 10, vec3 10 24 10 ]
                    [ boxOf -40 1 -28 -28 40 -20
                    , boxOf 28 1 -28 40 40 -20
                    , boxOf -20 -4 -20 20 24 20
                    , boxOf -40 -8 -28 40 1 -20
                    ]
                )

        "2352" ->
            Just (makeSlope 4 2 72 "2352.dat")

        "3823" ->
            Just
                { part = "3823.dat"
                , connections =
                    [ studAt 1 (vec3 -30 0 0)
                    , studAt 2 (vec3 30 0 0)
                    , antiStudAt 10 (vec3 -30 48 0)
                    , antiStudAt 11 (vec3 30 48 0)
                    , antiStudAt 12 (vec3 -30 48 -20)
                    , antiStudAt 13 (vec3 -10 48 -20)
                    , antiStudAt 14 (vec3 10 48 -20)
                    , antiStudAt 15 (vec3 30 48 -20)
                    ]
                , boundingBoxes = [ { min = vec3 -40 -4 -30, max = vec3 40 48 10 } ]
                }

        "3829c01" ->
            Just (steeringStand "3829c01.dat")

        -- ── Microscale, slopes and inverted slopes ─────────────────────
        -- Measured from the LDraw part files (kulits tree). New entries keep a
        -- single envelope box first (it sets drag collisions and where a freshly
        -- added part rests); only 15070's tooth and 4022's beam add a second box.
        "3941" ->
            -- Brick 2 x 2 round: axle hole through the centre (Y 0..20); vertical
            -- Technic points keep Health's stud rule on
            Just (withConnections (verticalAxleHole 300 10 20) (makeBrick 2 2 24 "3941.dat"))

        "4032b" ->
            -- Plate 2 x 2 round: axle hole through the top (Y 0..4)
            Just (withConnections (verticalAxleHole 300 2 4) (makeBrick 2 2 8 "4032b.dat"))

        "3811" ->
            -- Baseplate 32 x 32: 1024 studs, no anti-studs
            Just baseplate32x32

        "3867" ->
            -- Baseplate 16 x 16: 256 studs, no anti-studs
            Just baseplate16x16

        "63864" ->
            -- Tile 1 x 3
            Just (makeTile 3 1 "63864.dat")

        "60481a" ->
            -- Slope 65 2 x 1 x 2
            Just (makeSlope 1 2 48 "60481a.dat")

        "35464" ->
            -- Slope 45 1 x 1 double: origin at the bottom (like 54200), no studs
            Just (makePart "35464.dat" [] [ vec3 0 0 0 ] [ boxOf -10 -16 -10 10 0 10 ])

        "85984" ->
            -- Slope 31 1 x 2 x 2/3 (cheese slope): origin at the bottom
            Just (makePart "85984.dat" [] [ vec3 -10 0 0, vec3 10 0 0 ] [ boxOf -20 -16 -10 20 0 10 ])

        -- Curved slopes whose underside steps (11477, 15068, 93273, 50950, 61678):
        -- one box per underside level, the lowest first, so each anti-stud sits
        -- at its box's bottom (verified against the geometry's step walls).
        "11477" ->
            -- Slope curved 2 x 1: origin at the bottom; the high end's underside is
            -- a plate-high recess (rim Y −8, ceiling Y −12) that takes a stud too
            Just (makePart "11477.dat" [] [ vec3 0 0 -10, vec3 0 -8 10 ] [ boxOf -10 -16 -20 10 0 0, boxOf -10 -16 0 10 -8 20 ])

        "15068" ->
            -- Slope curved 2 x 2 x 2/3: origin at the bottom; the front half is a
            -- plate-high recess (underside post at (0, −8, 10)) that takes studs at Y −8
            Just (makePart "15068.dat" [] [ vec3 -10 0 -10, vec3 10 0 -10, vec3 -10 -8 10, vec3 10 -8 10 ] [ boxOf -20 -16 -20 20 0 0, boxOf -20 -16 0 20 -8 20 ])

        "93273" ->
            -- Slope curved 4 x 1 double: origin at the bottom, the ends sit on studs,
            -- the middle is a plate-high recess (post at (0, −8, 0)) taking studs at Y −8
            Just (makePart "93273.dat" [] [ vec3 0 0 -30, vec3 0 -8 -10, vec3 0 -8 10, vec3 0 0 30 ] [ boxOf -10 -16 -40 10 0 -20, boxOf -10 -16 -20 10 -8 20, boxOf -10 -16 20 10 0 40 ])

        "50950" ->
            -- Slope curved 3 x 1: origin at the top, no studs; the low end's underside
            -- (rim Y 16, inner walls x ±6) takes a stud at (0, 16, 20)
            Just (makePart "50950.dat" [] [ vec3 0 24 -20, vec3 0 24 0, vec3 0 16 20 ] [ boxOf -10 0 -30 10 24 10, boxOf -10 0 10 10 16 30 ])

        "61678" ->
            -- Slope curved 4 x 1: origin at the top, no studs; the lower half's
            -- underside steps up: a recess at Y 16 (z 0..16, inner walls x ±6) and a
            -- 4 LDU deep cavity at Y 8 (box5 z 20..36) each take a stud
            Just (makePart "61678.dat" [] [ vec3 0 24 -30, vec3 0 24 -10, vec3 0 16 10, vec3 0 8 30 ] [ boxOf -10 0 -40 10 24 0, boxOf -10 0 0 10 16 20, boxOf -10 0 20 10 8 40 ])

        "13547" ->
            -- Slope curved 4 x 1 inverted: studs at Y 8 (z 0, −20), hollow studs at
            -- Y 0 (z −40, −60); one anti-stud = the plate end's cavity (rim Y 16,
            -- ceiling Y 11, inner walls x ±6). The underside curves from Y 24 at
            -- z −10 up to Y 2 at z −67. Boxes: the studded part over the curve's
            -- low end (it reaches the bottom), the hollow-stud end, the plate end.
            -- The hollow studs hold bars: z −40's bore runs down to Y 13, z −60's is
            -- the stud only.
            Just
                (withConnections
                    [ barHoleAt 40 (vec3 0 9 -40) (vec3 0 -1 0), barHoleAt 41 (vec3 0 -4 -60) (vec3 0 -1 0) ]
                    (makePart "13547.dat"
                        [ vec3 0 8 0, vec3 0 8 -20, vec3 0 0 -40, vec3 0 0 -60 ]
                        [ vec3 0 16 0 ]
                        [ boxOf -10 4 -30 10 24 -10, boxOf -10 -4 -70 10 22 -30, boxOf -10 4 -10 10 16 10 ]
                    )
                )

        "41769a" ->
            -- Wedge plate 4 x 2 right: studs and anti-studs on the x = 10 column
            -- only; the underside's taper wall (inner face x ≈ −8 at z 10, ≈ −13.4
            -- at z 30) leaves no room for a stud on the x = −10 column
            Just
                (makePart "41769a.dat"
                    (List.map (\z -> vec3 10 0 z) (centeredPitch 4))
                    (List.map (\z -> vec3 10 8 z) (centeredPitch 4))
                    [ boxOf -20 -4 -40 20 8 40 ]
                )

        "41770a" ->
            -- Wedge plate 4 x 2 left: mirror of 41769a
            Just
                (makePart "41770a.dat"
                    (List.map (\z -> vec3 -10 0 z) (centeredPitch 4))
                    (List.map (\z -> vec3 -10 8 z) (centeredPitch 4))
                    [ boxOf -20 -4 -40 20 8 40 ]
                )

        "3665b" ->
            -- Slope 45 2 x 1 inverted
            Just (makeInvertedSlope 1 2 "3665b.dat")

        "3660b" ->
            -- Slope 45 2 x 2 inverted
            Just (makeInvertedSlope 2 2 "3660b.dat")

        "3747b" ->
            -- Slope 33 3 x 2 inverted: the middle row's hollow studs have bores down
            -- to Y 14 that hold bars
            Just
                (withConnections
                    [ barHoleAt 40 (vec3 -10 10 -20) (vec3 0 -1 0), barHoleAt 41 (vec3 10 10 -20) (vec3 0 -1 0) ]
                    (makeInvertedSlope 2 3 "3747b.dat")
                )

        "24201" ->
            -- Slope curved 2 x 1 inverted: two hollow studs (each holds a bar end), the
            -- front one a plate lower; the underside has no flat face, so no anti-studs
            Just
                (withConnections
                    [ barHoleAt 40 (vec3 0 -4 0) (vec3 0 -1 0), barHoleAt 41 (vec3 0 4 20) (vec3 0 -1 0) ]
                    (makePart "24201.dat" [ vec3 0 0 0, vec3 0 8 20 ] [] [ boxOf -10 -4 -10 10 16 30 ])
                )

        "98283" ->
            -- Brick 1 x 2 with masonry profile
            Just (makeBrick 2 1 24 "98283.dat")

        "2877" ->
            -- Brick 1 x 2 with grille
            Just (makeBrick 2 1 24 "2877.dat")

        "30136" ->
            -- Brick 1 x 2 log
            Just (makeBrick 2 1 24 "30136.dat")

        "4490" ->
            -- Arch 1 x 3: anti-studs only under the legs; the opening (|x| < 10)
            -- is inside the envelope box
            Just
                (makePart "4490.dat"
                    [ vec3 -20 0 0, vec3 0 0 0, vec3 20 0 0 ]
                    [ vec3 -20 24 0, vec3 20 24 0 ]
                    [ boxOf -30 -4 -10 30 24 10 ]
                )

        "3659" ->
            -- Arch 1 x 4: anti-studs only under the legs (opening |x| < 20)
            Just
                (makePart "3659.dat"
                    [ vec3 -30 0 0, vec3 -10 0 0, vec3 10 0 0, vec3 30 0 0 ]
                    [ vec3 -30 24 0, vec3 30 24 0 ]
                    [ boxOf -40 -4 -10 40 24 10 ]
                )

        "87552" ->
            -- Panel 1 x 2 x 2 with side supports (front pocket enclosed in the box)
            Just (makeBrick 2 1 48 "87552.dat")

        "4865b" ->
            -- Panel 1 x 2 x 1: no studs, wall z 6..10 Y 0..16 over a plate base
            Just (makePart "4865b.dat" [] [ vec3 -10 24 0, vec3 10 24 0 ] [ boxOf -20 0 -10 20 24 10 ])

        "3633" ->
            -- Fence 1 x 4 x 1 lattice: no studs, lattice z −10..−4 over a plate base
            Just
                (makePart "3633.dat"
                    []
                    [ vec3 -30 24 0, vec3 -10 24 0, vec3 10 24 0, vec3 30 24 0 ]
                    [ boxOf -40 0 -10 40 24 10 ]
                )

        "4589" ->
            -- Cone 1 x 1: the hollow stud's bore (Y −4..12) holds a bar (its end point 4
            -- LDU above the bore's floor), an axle hole below it (Y 12..18)
            Just (withConnections (barHoleAt 40 (vec3 0 8 0) (vec3 0 -1 0) :: verticalAxleHole 300 15 6) (makeBrick 1 1 24 "4589.dat"))

        "3942c" ->
            -- Cone 2 x 2 x 2: one centre top stud, no centre anti-stud
            Just
                (makePart "3942c.dat"
                    [ vec3 0 0 0 ]
                    [ vec3 -10 48 -10, vec3 10 48 -10, vec3 -10 48 10, vec3 10 48 10 ]
                    [ boxOf -20 -4 -20 20 48 20 ]
                )

        "4740" ->
            -- Dish 2 x 2 inverted: one centre top stud; the centre tube takes a
            -- stud inside it and the four cells round it
            Just
                (makePart "4740.dat"
                    [ vec3 0 0 0 ]
                    (vec3 0 8 0 :: grid2x2At 8)
                    [ boxOf -20 -4 -20 20 8 20 ]
                )

        "43888" ->
            -- Brick 1 x 1 x 6 round pillar (the hollow stud holds a bar end)
            Just (withConnections [ barHoleAt 40 (vec3 0 -4 0) (vec3 0 -1 0) ] (makeBrick 1 1 144 "43888.dat"))

        "87994" ->
            -- Bar 3L
            Just (makeBar 3 "87994.dat")

        "3957a" ->
            -- Antenna 4H: one anti-stud at the bottom, 4 LDU mast shaft from Y −84 to −4
            Just
                (withConnections
                    [ barAt 20 (vec3 0 -80 0) (vec3 0 1 0)
                    , barAt 21 (vec3 0 -60 0) (vec3 0 1 0)
                    , barAt 22 (vec3 0 -48 0) (vec3 0 1 0)
                    , barAt 23 (vec3 0 -40 0) (vec3 0 1 0)
                    , barAt 24 (vec3 0 -20 0) (vec3 0 1 0)
                    , barAt 25 (vec3 0 -8 0) (vec3 0 1 0)
                    ]
                    (makePart "3957a.dat" [] [ vec3 0 8 0 ] [ boxOf -8 -88 -8 8 8 8 ])
                )

        "61252" ->
            -- Plate 1 x 1 with horizontal clip: the held bar runs along X, centred
            -- (0, 2, −20); the clip ring stays outside the box (like makeClipPlate)
            Just (withConnections [ clipAt 20 (vec3 0 2 -20) (vec3 1 0 0) ] (makeBrick 1 1 8 "61252.dat"))

        "15070" ->
            -- Plate 1 x 1 with tooth: the tooth is a second box, so a fresh ground
            -- add (first box only) sinks it 16 LDU until the mesh is built
            let
                plate =
                    makeBrick 1 1 8 "15070.dat"
            in
            Just { plate | boundingBoxes = plate.boundingBoxes ++ [ boxOf -10 0 -18 10 24 -10 ] }

        "33291" ->
            -- Plate 1 x 1 round with flower petals: the petals (r12, Y 0..3) are a
            -- second box, like 15070's tooth
            let
                plate =
                    makeBrick 1 1 8 "33291.dat"
            in
            Just { plate | boundingBoxes = plate.boundingBoxes ++ [ boxOf -12 0 -12 12 3 12 ] }

        "32607" ->
            -- Plant plate 1 x 1 with leaves (leaves inside the box)
            Just (makePart "32607.dat" [ vec3 0 0 0 ] [ vec3 0 8 0 ] [ boxOf -10 -4 -26 28 8 10 ])

        "2423" ->
            -- Plant leaves 4 x 3: six leaf studs and one stud tube, under the centre
            -- (the far leaf tip has none); the 3-LDU leaves are boxed to Y 8
            Just
                (makePart "2423.dat"
                    [ vec3 0 0 0, vec3 -20 0 -20, vec3 20 0 -20, vec3 -20 0 -40, vec3 20 0 -40, vec3 0 0 -60 ]
                    [ vec3 0 8 0 ]
                    [ boxOf -26 -4 -68 26 8 10 ]
                )

        "24866" ->
            -- Plate 1 x 1 round with 5 petals
            Just (makeBrick 1 1 8 "24866.dat")

        -- ── Every other visible curated part ───────────────────────────
        -- Plates, tiles and baseplates
        "3032" ->
            Just (makeBrick 6 4 8 "3032.dat")

        "3035" ->
            Just (makeBrick 8 4 8 "3035.dat")

        "3036" ->
            Just (makeBrick 8 6 8 "3036.dat")

        "3030" ->
            Just (makeBrick 10 4 8 "3030.dat")

        "3029" ->
            Just (makeBrick 12 4 8 "3029.dat")

        "3028" ->
            Just (makeBrick 12 6 8 "3028.dat")

        "3027" ->
            Just (makeBrick 16 6 8 "3027.dat")

        "4477" ->
            Just (makeBrick 10 1 8 "4477.dat")

        "3023bp00" ->
            Just (makeBrick 2 1 8 "3023bp00.dat")

        "4162" ->
            Just (makeTile 8 1 "4162.dat")

        "26603" ->
            Just (makeTile 3 2 "26603.dat")

        "14769" ->
            Just (makeTile 2 2 "14769.dat")

        "3069bp64" ->
            Just (makeTile 2 1 "3069bp64.dat")

        "14719" ->
            -- Tile 2 x 2 corner: two boxes for the L shape
            Just
                (makePart "14719.dat"
                    []
                    [ vec3 0 8 0, vec3 20 8 0, vec3 0 8 20 ]
                    [ boxOf -10 0 -10 30 8 10, boxOf -10 0 10 10 8 30 ]
                )

        "18674" ->
            -- Plate 2 x 2 round with a centre stud
            Just
                (makePart "18674.dat"
                    [ vec3 0 0 0 ]
                    [ vec3 -10 8 -10, vec3 10 8 -10, vec3 -10 8 10, vec3 10 8 10 ]
                    [ boxOf -20 -4 -20 20 8 20 ]
                )

        -- Bricks, slopes, arches, round parts and Technic basics
        "3001b" ->
            Just (makeBrick 4 2 24 "3001b.dat")

        "3245c" ->
            Just (makeBrick 2 1 48 "3245c.dat")

        "60593" ->
            Just (makeBrick 2 1 72 "60593.dat")

        "59900" ->
            -- Cone 1 x 1 with top groove: the hollow stud's bore (Y −4..8) holds a bar,
            -- an axle hole below it (Y 8..18)
            Just (withConnections (barHoleAt 40 (vec3 0 4 0) (vec3 0 -1 0) :: verticalAxleHole 300 13 10) (makeBrick 1 1 24 "59900.dat"))

        "4286" ->
            Just (makeSlope 1 3 24 "4286.dat")

        "4460b" ->
            Just (makeSlope 1 2 72 "4460b.dat")

        "3678b" ->
            Just (makeSlope 2 2 48 "3678b.dat")

        "3044b" ->
            -- Slope 45 2 x 1 double: no studs
            Just (makePart "3044b.dat" [] [ vec3 0 24 -10, vec3 0 24 10 ] [ boxOf -10 0 -20 10 24 20 ])

        "3048b" ->
            -- Slope 45 1 x 2 triple: no studs
            Just (makePart "3048b.dat" [] [ vec3 -10 24 0, vec3 10 24 0 ] [ boxOf -20 0 -10 20 24 10 ])

        "3045" ->
            -- Slope 45 2 x 2 double convex: origin at a corner stud, the 2 x 2 centred at (10, −10)
            Just
                (makePart "3045.dat"
                    [ vec3 0 0 0 ]
                    cornerSlopeAntiStuds
                    [ boxOf -10 -4 -30 30 24 10 ]
                )

        "3046" ->
            -- Slope 45 2 x 2 double concave: three studs, origin at a corner stud
            Just
                (makePart "3046.dat"
                    [ vec3 0 0 0, vec3 20 0 0, vec3 0 0 -20 ]
                    cornerSlopeAntiStuds
                    [ boxOf -10 -4 -30 30 24 10 ]
                )

        "30413" ->
            -- Panel 1 x 4 x 1: no studs
            Just
                (makePart "30413.dat"
                    []
                    [ vec3 -30 24 0, vec3 -10 24 0, vec3 10 24 0, vec3 30 24 0 ]
                    [ boxOf -40 0 -10 40 24 10 ]
                )

        "3455" ->
            -- Arch 1 x 6: anti-studs only under the legs
            Just
                (makePart "3455.dat"
                    (List.map (\x -> vec3 x 0 0) (centeredPitch 6))
                    [ vec3 -50 24 0, vec3 50 24 0 ]
                    [ boxOf -60 -4 -10 60 24 10 ]
                )

        "6182" ->
            -- Arch 1 x 4 x 2: anti-studs only under the legs
            Just
                (makePart "6182.dat"
                    (List.map (\x -> vec3 x 0 0) (centeredPitch 4))
                    [ vec3 -30 48 0, vec3 30 48 0 ]
                    [ boxOf -40 -4 -10 40 48 10 ]
                )

        "2489" ->
            -- Barrel 2 x 2 x 1.67: open top, anti-studs underneath, a short axle
            -- hole in the bottom (Y 32..36)
            Just
                (makePart "2489.dat"
                    []
                    [ vec3 -10 40 -10, vec3 10 40 -10, vec3 -10 40 10, vec3 10 40 10 ]
                    [ boxOf -20 -4 -20 20 40 20 ]
                    |> withConnections (verticalAxleHole 300 34 4)
                )

        "35442" ->
            -- Plate gear 6 tooth 2 x 2
            Just
                (makePart "35442.dat"
                    grid2x2Studs
                    (grid2x2At 8)
                    [ boxOf -33.4 -4 -37.5 33.4 8 37.5 ]
                )

        "51739" ->
            -- Wing 2 x 4
            Just
                (makePart "51739.dat"
                    grid2x2Studs
                    (grid2x2At 8)
                    [ boxOf -38.5 -4 -20 38.5 8 20 ]
                )

        "61485" ->
            -- Turntable flat base 4 x 4: 16 anti-studs on the 4 x 4 grid
            Just
                (makePart "61485.dat"
                    []
                    (List.concatMap (\x -> List.map (\z -> vec3 x 8 z) (centeredPitch 4)) (centeredPitch 4))
                    [ boxOf -40 -4 -40 40 8 40 ]
                )

        "3680" ->
            -- Turntable 2 x 2 base: an r17.5 recess (y 0..4) with a centre hole for
            -- the top's snap post; pivot point on the recess floor (0, 4, 0), facing up
            Just
                (withConnections [ hingeAt 60 (TurntableBase Plate2x2) (vec3 0 4 0) (vec3 0 -1 0) (vec3 1 0 0) ]
                    (makePart "3680.dat" [] (grid2x2At 8) [ boxOf -20 0 -20 20 8 20 ])
                )

        "4459" ->
            Just (makeTechnicPin 10 True "4459.dat")

        "87083" ->
            -- Axle 4 with stop
            Just (makeAxleWithStop 4 "87083.dat")

        "55013" ->
            -- Axle 8 with stop
            Just (makeAxleWithStop 8 "55013.dat")

        -- Clips (the held bar's centre, normal along the bar; clip rings stay outside the boxes)
        "4081b" ->
            -- Plate 1 x 1 with light attachment, thick ring: the closed ring's r4 bore
            -- (x −4..4 at (0, 2, −20)) holds a bar pushed through it along X
            Just (withConnections [ barHoleAt 40 (vec3 0 2 -20) (vec3 1 0 0) ] (makeBrick 1 1 8 "4081b.dat"))

        "63868" ->
            Just (withConnections [ clipAt 20 (vec3 30 2 0) (vec3 0 0 1) ] (makeBrick 2 1 8 "63868.dat"))

        "2555" ->
            Just (withConnections [ clipAt 20 (vec3 0 -6 0) (vec3 0 0 1) ] (makeTile 1 1 "2555.dat"))

        "15712" ->
            Just (withConnections [ clipAt 20 (vec3 0 -6 0) (vec3 0 0 1) ] (makeTile 1 1 "15712.dat"))

        "2335" ->
            -- Flag 2 x 2: two clips on a vertical bar along Y
            Just
                (withConnections
                    [ clipAt 20 (vec3 0 4 0) (vec3 0 1 0), clipAt 21 (vec3 0 36 0) (vec3 0 1 0) ]
                    (makePart "2335.dat" [] [] [ boxOf -2 0 10 2 40 50 ])
                )

        "30258" ->
            -- Road sign 2 x 2 with clip (clip point measured approximate, ±0.5 LDU)
            Just
                (withConnections
                    [ clipAt 20 (vec3 0 0 0) (vec3 0 1 0) ]
                    (makePart "30258.dat" [] [] [ boxOf -20 -20 -9 20 20 -6 ])
                )

        -- Inferred or simplified layouts (to verify in Studio)
        "6005" ->
            -- Arch 1 x 3 x 2 with curved top: stud on the low end, the anti-stud
            -- under its ledge at Y 16 (box5 cavity Y 12..16, inner walls x ±6) is
            -- verified against the geometry
            Just
                (makePart "6005.dat"
                    [ vec3 0 8 0 ]
                    [ vec3 0 48 -40, vec3 0 16 0 ]
                    [ boxOf -10 0 -50 10 48 -10, boxOf -10 4 -10 10 16 10 ]
                )

        "2654a" ->
            -- Dish 2 x 2 with rim: a domed underside with one centre recess (inferred anti-stud)
            Just (makePart "2654a.dat" grid2x2Studs [ vec3 0 8 0 ] [ boxOf -20 -4 -20 20 8 20 ])

        "32028" ->
            -- Plate 1 x 2 with door rail: the rail cannot snap a door
            let
                plate =
                    makeBrick 2 1 8 "32028.dat"
            in
            Just { plate | boundingBoxes = [ boxOf -20 -4 -19 20 8 10 ] }

        "92013" ->
            -- Brick 2 x 2 with ball socket: the socket (type 3, a tow ball's) is
            -- centred at (40, 10, 0) (its housing shell, s\92013s01, is r13 round
            -- that point) and opens along +X; the housing is the second box.
            -- Vertical axle hole through the centre (Y 0..16).
            let
                b =
                    makeBrick 2 2 24 "92013.dat"
            in
            Just
                { b
                    | connections =
                        b.connections
                            ++ verticalAxleHole 300 8 16
                            ++ [ technicAt 50 (BallSocketFemale Towball) (vec3 40 10 0) (vec3 1 0 0) ]
                    , boundingBoxes = b.boundingBoxes ++ [ boxOf 20 0 -20 49.25 20 20 ]
                }

        "4022" ->
            -- Train buffer beam: deck box first (its max Y carries the anti-studs),
            -- beam second; a fresh ground add sinks the beam until the mesh is built
            Just
                (makePart "4022.dat"
                    []
                    (grid2x2At 8)
                    [ boxOf -61 0 -53 61 8 20, boxOf -65 8 -54 65 40 -20 ]
                )

        "4315" ->
            -- Hinge plate 1 x 4 with car roof holder: plate only, holder omitted
            Just (makeBrick 4 1 8 "4315.dat")

        "44570" ->
            -- Hinge plate 3 x 4 locking. The tubes sit at z -20 (stud4 at x ±20, a
            -- partial tube at x 0), so only the z -30 and -10 rows take a stud; the
            -- z +10 row grips nothing. Two pairs of click fingers (clh4 at (±20, 2,
            -- 26)) turn round pivots at (±20, 2, 30), axis X.
            let
                positions =
                    List.concatMap (\x -> List.map (\z -> ( x, z )) [ 10, -10, -30 ]) (centeredPitch 4)
            in
            Just
                (withConnections
                    [ hingeAt 60 (HingeFemale ClickHinge) (vec3 -20 2 30) (vec3 1 0 0) (vec3 0 0 -1)
                    , hingeAt 61 (HingeFemale ClickHinge) (vec3 20 2 30) (vec3 1 0 0) (vec3 0 0 -1)
                    ]
                    (makePart "44570.dat"
                        (List.map (\( x, z ) -> vec3 x 0 z) positions)
                        (positions |> List.filter (\( _, z ) -> z < 0) |> List.map (\( x, z ) -> vec3 x 8 z))
                        [ boxOf -40 -4 -40 40 8 20 ]
                    )
                )

        "32209" ->
            -- Axle 5.5 with stop
            Just
                { part = "32209.dat"
                , connections =
                    List.indexedMap
                        (\idx x -> technicAt (idx + 1) (TechnicAxleMale { length = 107.5 }) (vec3 x 0 0) (vec3 1 0 0))
                        [ -45, -25, -5, 15, 35 ]
                , boundingBoxes = [ boxOf -55 -8 -8 52.5 8 8 ]
                }

        "32235" ->
            -- Axle flexible 19 (straight): the axle cross runs only |x| ≤ 166, the
            -- round ends (with their stud3a holes) carry no axle points
            let
                b =
                    makeAxle 19 "32235.dat"
            in
            Just { b | connections = List.filter (\c -> abs (Vec3.getX c.localPosition) < 170) b.connections }

        "32054" ->
            -- Pin long with stop bush: friction pin x −10..30, the bush end
            -- (x −30..−10) is an axle hole
            Just
                { part = "32054.dat"
                , connections =
                    [ technicAt 1 (TechnicPinMale { length = 20, friction = True }) (vec3 20 0 0) (vec3 1 0 0)
                    , technicAt 2 (TechnicPinMale { length = 20, friction = True }) (vec3 0 0 0) (vec3 1 0 0)
                    , technicAt 3 (TechnicAxleFemale { length = 20 }) (vec3 -20 0 0) (vec3 -1 0 0)
                    ]
                , boundingBoxes = [ boxOf -30 -9 -9 30 9 9 ]
                }

        "15100" ->
            -- Pin with pin hole
            Just
                { part = "15100.dat"
                , connections =
                    [ technicAt 1 (TechnicPinMale { length = 20, friction = True }) (vec3 20 0 0) (vec3 1 0 0)
                    , technicAt 2 (TechnicPinFemale { length = 20 }) (vec3 0 0 0) (vec3 0 1 0)
                    ]
                , boundingBoxes = [ boxOf -9 -10 -9 30 10 9 ]
                }

        "18654" ->
            -- Technic beam 1 (a single pin hole along Y)
            Just
                { part = "18654.dat"
                , connections = [ technicAt 1 (TechnicPinFemale { length = 20 }) (vec3 0 0 0) (vec3 0 1 0) ]
                , boundingBoxes = [ boxOf -9 -10 -9 9 10 9 ]
                }

        "15459" ->
            -- Technic suspension arm 1 x 5: pin holes along X
            Just
                { part = "15459.dat"
                , connections =
                    List.indexedMap
                        (\idx z -> technicAt (idx + 1) (TechnicPinFemale { length = 20 }) (vec3 0 0 z) (vec3 1 0 0))
                        [ 0, -20, -40, -60 ]
                , boundingBoxes = [ boxOf -10 -9 -90 10 9 9 ]
                }

        "32526" ->
            -- Technic beam 3 x 5 bent 90
            Just
                { part = "32526.dat"
                , connections =
                    List.indexedMap
                        (\idx position -> technicAt (idx + 1) (TechnicPinFemale { length = 20 }) position (vec3 0 1 0))
                        [ vec3 0 0 0, vec3 0 0 20, vec3 0 0 40, vec3 0 0 60, vec3 0 0 80, vec3 20 0 80, vec3 40 0 80 ]
                , boundingBoxes = [ boxOf -9 -10 -9 9 10 89, boxOf -9 -10 71 49 10 89 ]
                }

        "32527" ->
            -- Panel fairing #5: two pin holes along Z
            Just
                { part = "32527.dat"
                , connections = fairingPinHoles
                , boundingBoxes = [ boxOf -36.5 -59 -20 9 -4 79.7 ]
                }

        "32528" ->
            -- Panel fairing #6 (mirror of 32527)
            Just
                { part = "32528.dat"
                , connections = fairingPinHoles
                , boundingBoxes = [ boxOf -9 -59 -20 36.5 -4 79.7 ]
                }

        "4185a" ->
            -- Technic wedge belt wheel: an axle hole along Z
            Just
                { part = "4185a.dat"
                , connections = makeAxleHolePoints 1 5 (vec3 0 0 0)
                , boundingBoxes = [ boxOf -30 -30 -5 30 30 5 ]
                }

        "6628" ->
            -- Pin towball with friction: the tow ball (8-8sphe r8) centred at (-10, 0, 0)
            Just
                { part = "6628.dat"
                , connections =
                    [ technicAt 1 (TechnicPinMale { length = 20, friction = True }) (vec3 10 0 0) (vec3 1 0 0)
                    , technicAt 50 (BallMale Towball) (vec3 -10 0 0) (vec3 -1 0 0)
                    ]
                , boundingBoxes = [ boxOf -18 -8 -8 20 8 8 ]
                }

        "2736" ->
            -- Axle towball: the tow ball (8-8sphe r8) centred at (-12, 0, 0)
            Just
                { part = "2736.dat"
                , connections =
                    [ technicAt 1 (TechnicAxleMale { length = 17.5 }) (vec3 8.75 0 0) (vec3 1 0 0)
                    , technicAt 50 (BallMale Towball) (vec3 -12 0 0) (vec3 -1 0 0)
                    ]
                , boundingBoxes = [ boxOf -20 -8 -8 17.5 8 8 ]
                }

        "53585" ->
            -- Technic ball joint with axle hole along Y: the Constraction ball (r12.8)
            -- is centred at the origin
            Just
                { part = "53585.dat"
                , connections =
                    [ technicAt 50 (BallMale Constraction) (vec3 0 0 0) (vec3 0 1 0)
                    , technicAt 1 (TechnicAxleFemale { length = 15 }) (vec3 0 0 0) (vec3 0 1 0)
                    , technicAt 2 (TechnicAxleFemale { length = 15 }) (vec3 0 7.5 0) (vec3 0 1 0)
                    , technicAt 3 (TechnicAxleFemale { length = 15 }) (vec3 0 -7.5 0) (vec3 0 -1 0)
                    ]
                , boundingBoxes = [ boxOf -12.8 -9.6 -12.8 12.8 9.6 12.8 ]
                }

        "60176" ->
            -- Constraction connector 3 x 2 with ball socket: axle hole along X, a
            -- second one along Y at z 20, and the socket (s\60176s02, inner r12.75)
            -- centred at (0, 0, -20), open toward -Z
            Just
                { part = "60176.dat"
                , connections =
                    [ technicAt 1 (TechnicAxleFemale { length = 40 }) (vec3 0 0 0) (vec3 1 0 0)
                    , technicAt 50 (BallSocketFemale Constraction) (vec3 0 0 -20) (vec3 0 0 -1)
                    , technicAt 2 (TechnicAxleFemale { length = 20 }) (vec3 0 0 20) (vec3 0 1 0)
                    ]
                , boundingBoxes = [ boxOf -20 -10 -29.2 20 10 30 ]
                }

        -- Hinge and turntable halves: the pivot point sits on the rotation axis (normal
        -- = axis); box = plate body only
        "2429" ->
            -- Hinge plate 1 x 4 swivel base: the swivel's knuckle at the origin turns
            -- about Y on the top's pin (connect2 at y 4..8), the pivot point at y 4
            Just
                (withConnections [ hingeAt 60 (HingeFemale SwivelHinge) (vec3 0 4 0) (vec3 0 1 0) (vec3 -1 0 0) ]
                    (makePart "2429.dat"
                        [ vec3 -30 0 10, vec3 -10 0 10 ]
                        [ vec3 -30 8 10, vec3 -10 8 10 ]
                        [ boxOf -40 -4 0 0 8 20 ]
                    )
                )

        "2430" ->
            -- Hinge plate 1 x 4 swivel top: its swivel pin (connect2, y 4..8) at the
            -- origin, the same pivot as 2429's (y 4), so mated halves share an origin
            Just
                (withConnections [ hingeAt 60 (HingeMale SwivelHinge) (vec3 0 4 0) (vec3 0 1 0) (vec3 1 0 0) ]
                    (makePart "2430.dat"
                        [ vec3 10 0 10, vec3 30 0 10 ]
                        [ vec3 10 8 10, vec3 30 8 10 ]
                        [ boxOf 0 -4 0 40 8 20 ]
                    )
                )

        "4275b" ->
            -- Hinge plate 1 x 2 with 3 fingers: knuckles (h2) round the pivot at
            -- (30, 4, 0), axis Z; mated with 4276b turned 180°, origins 60 apart
            Just (withConnections [ hingeAt 60 (HingeMale FingerHinge) (vec3 30 4 0) (vec3 0 0 1) (vec3 -1 0 0) ] (makeBrick 2 1 8 "4275b.dat"))

        "4276b" ->
            -- Hinge plate 1 x 2 with 2 fingers: knuckles (h1) round the pivot at
            -- (30, 4, 0), axis Z
            Just (withConnections [ hingeAt 60 (HingeFemale FingerHinge) (vec3 30 4 0) (vec3 0 0 1) (vec3 -1 0 0) ] (makeBrick 2 1 8 "4276b.dat"))

        "44301a" ->
            -- Hinge plate 1 x 2 locking with 1 finger: clh6 at (20, 2, 0) clicks round
            -- the pivot at (30, 2, 0), axis Z
            Just (withConnections [ hingeAt 60 (HingeMale ClickHinge) (vec3 30 2 0) (vec3 0 0 1) (vec3 -1 0 0) ] (makeBrick 2 1 8 "44301a.dat"))

        "44302a" ->
            -- Hinge plate 1 x 2 locking with 2 fingers: two clh4 at (26, 2, 0) round
            -- the pivot at (30, 2, 0), axis Z
            Just (withConnections [ hingeAt 60 (HingeFemale ClickHinge) (vec3 30 2 0) (vec3 0 0 1) (vec3 -1 0 0) ] (makeBrick 2 1 8 "44302a.dat"))

        "44568" ->
            -- Hinge plate 1 x 4 locking: the underside has one stud3 post at x 0, so
            -- only the cells beside it (x ±10) take a stud. Two click fingers (clh6d /
            -- clh6u at (±20, 2, −10)) turn round pivots at (±20, 2, −20), axis X;
            -- mated with 44570 (unturned), origins 50 apart on Z.
            let
                base =
                    makeBrick 4 1 8 "44568.dat"
            in
            Just
                { base
                    | connections =
                        List.filter (\c -> c.connType /= AntiStud || abs (Vec3.getX c.localPosition) < 11) base.connections
                            ++ [ hingeAt 60 (HingeMale ClickHinge) (vec3 -20 2 -20) (vec3 1 0 0) (vec3 0 0 1)
                               , hingeAt 61 (HingeMale ClickHinge) (vec3 20 2 -20) (vec3 1 0 0) (vec3 0 0 1)
                               ]
                }

        "3937" ->
            -- Hinge 1 x 2 base (anti-studs inferred): knuckles (±16..20, 10, 0) turn
            -- with the top's about X through (0, 10, 0); mated halves share an origin
            Just
                (withConnections [ hingeAt 60 (HingeFemale BrickHinge) (vec3 0 10 0) (vec3 1 0 0) (vec3 0 1 0) ]
                    (makePart "3937.dat" [] [ vec3 -10 24 0, vec3 10 24 0 ] [ boxOf -20 2 -10 20 24 10 ])
                )

        "3938" ->
            -- Hinge 1 x 2 top: pivot about X through (0, 10, 0), like 3937's
            Just
                (withConnections [ hingeAt 60 (HingeMale BrickHinge) (vec3 0 10 0) (vec3 1 0 0) (vec3 0 -1 0) ]
                    (makePart "3938.dat" [ vec3 -10 0 0, vec3 10 0 0 ] [] [ boxOf -20 -4 -10 20 16 10 ])
                )

        "3679" ->
            -- Turntable 2 x 2 top: disc r17.5 at y 0..4 and a snap post (r4, y 4..8)
            -- underneath. On 3680 the disc fills the base's r17.5 recess (y 0..4) and
            -- the post its centre hole, so the mated top is flush with the base's top
            -- face and both origins coincide: the pivot point is the disc's underside
            -- / the recess floor, (0, 4, 0), facing down.
            Just
                (withConnections [ hingeAt 60 (TurntableTop Plate2x2) (vec3 0 4 0) (vec3 0 1 0) (vec3 1 0 0) ]
                    (makePart "3679.dat" grid2x2Studs [] [ boxOf -17.5 -4 -17.5 17.5 8 17.5 ])
                )

        -- Decor: no connection points, measured box
        "3742" ->
            -- Plant flower (fits flower stems, which are not modelled)
            Just (makePart "3742.dat" [] [] [ boxOf -11 -4 -11.5 11 2 11.9 ])

        "3711" ->
            -- Technic chain link: clip at z = 0 and pin bar at z = 16 along X (16 LDU pitch)
            Just
                (withConnections
                    [ clipAt 20 (vec3 0 0 0) (vec3 1 0 0)
                    , barAt 21 (vec3 0 0 16) (vec3 1 0 0)
                    ]
                    (makePart "3711.dat" [] [] [ boxOf -9.7 -5 -5 9.8 5 21 ])
                )

        "92338-f1" ->
            -- Chain 5 Links, straight: end rings (bar holes along Y) at z = 0 and z = 100
            Just (chain5Links "92338-f1.dat" 8)

        "92338-f2" ->
            -- Chain 5 Links, catenary: the same end rings, the middle links sag to y = 15.7
            Just (chain5Links "92338-f2.dat" 15.7)

        "30104k01" ->
            -- Minifig chain end: hollow stud (its bore holds a bar along Y) over a stud
            -- tube, and a ring toward +Z (x ±5.5, y 0..3, to z 20) for a link
            Just
                (withConnections [ barHoleAt 40 (vec3 0 -2 0) (vec3 0 -1 0) ]
                    (makePart "30104k01.dat" [ vec3 0 0 0 ] [ vec3 0 8 0 ] [ boxOf -8 -4 -8 8 8 8, boxOf -5.5 0 8 5.5 3 20 ])
                )

        "30104k02" ->
            -- Minifig chain link: interlocks only with other links (not modelled)
            Just (makePart "30104k02.dat" [] [] [ boxOf -5.5 -14.5 -1.5 5.5 5.5 1.5 ])

        "48729a" ->
            -- Bar 1.5L with clip: the clip's r4 bore at the origin along Z, the bar r4
            -- along Y from 6.4 to 31 (rounded end). The clip body is left out of the
            -- box so a held bar does not collide (D8).
            Just
                (withConnections
                    [ clipAt 20 (vec3 0 0 0) (vec3 0 0 1)
                    , barAt 21 (vec3 0 12 0) (vec3 0 1 0)
                    , barAt 22 (vec3 0 26 0) (vec3 0 1 0)
                    ]
                    (makePart "48729a.dat" [] [] [ boxOf -4 6.4 -4 4 31 4 ])
                )

        "64644" ->
            -- Minifig telescope: hollow stud on top (its r4 bore, y 2..18, holds a bar
            -- along Y), an r6 socket open at y 40 (a stud fits), body r8
            Just
                (withConnections [ barHoleAt 40 (vec3 0 2 0) (vec3 0 -1 0) ]
                    (makePart "64644.dat" [ vec3 0 0 0 ] [ vec3 0 40 0 ] [ boxOf -8 -4 -8 8 40 8 ])
                )

        "4790" ->
            -- Boat ship's wheel with unslotted pin: hub stud at y 0, spokes and rim at
            -- y 0..14 (r52), hub r9 to y 20 and an r6 shaft y 22..40 that plugs into a
            -- pin hole like a frictionless Technic pin (medium confidence: the shaft
            -- is hollow (r4 bore), it could also be read as a bar; verify in the studio)
            Just
                (withConnections [ technicAt 20 (TechnicPinMale { length = 18, friction = False }) (vec3 0 31 0) (vec3 0 1 0) ]
                    (makePart "4790.dat" [ vec3 0 0 0 ] [] [ boxOf -9 -4 -9 9 40 9, boxOf -52 0 -52 52 14 52 ])
                )

        "2417" ->
            -- Plant leaves 6 x 5: 14 leaf studs (hollow); stud tubes (stud4/stud4a)
            -- open at y 8 under six of them
            Just
                (makePart "2417.dat"
                    [ vec3 -40 0 0
                    , vec3 -40 0 20
                    , vec3 -40 0 40
                    , vec3 -20 0 -40
                    , vec3 -20 0 -20
                    , vec3 -20 0 40
                    , vec3 0 0 -60
                    , vec3 0 0 0
                    , vec3 20 0 -40
                    , vec3 20 0 -20
                    , vec3 20 0 40
                    , vec3 40 0 0
                    , vec3 40 0 20
                    , vec3 40 0 40
                    ]
                    [ vec3 0 8 0, vec3 -40 8 0, vec3 40 8 0, vec3 -40 8 40, vec3 40 8 40, vec3 0 8 -60 ]
                    [ boxOf -48 -4 -68 48 8 48 ]
                )

        "3470" ->
            -- Plant tree pine small: a 2 x 2 round base (y 0..8) with a stud4 tube, so
            -- the four cells around it take a stud; no top stud
            Just (makePart "3470.dat" [] (grid2x2At 8) [ boxOf -24 0 -24 24 8 24, boxOf -43 -136 -43 43 0 43 ])

        "3471" ->
            -- Plant tree pine large: the same base as 3470
            Just (makePart "3471.dat" [] (grid2x2At 8) [ boxOf -24 0 -24 24 8 24, boxOf -44 -151 -44 44 0 44 ])

        "125c01" ->
            -- Boat hull 8 x 28 x 3 (with dark grey top). Studs exact (132, from the
            -- geometry): deck rims at y 0, stern step at y 24, the well floor at y 64.
            -- Boxes approximate: keel y 60..89.3 (z -228..177), bow, side walls
            -- (open well x ±40, z -140..140, floor y 64), stern block, stern step
            -- (y 20..36, z 180..220).
            let
                zs a b =
                    List.map (\i -> toFloat (a + 20 * i)) (List.range 0 ((b - a) // 20))

                rows y xs zList =
                    List.concatMap (\x -> List.map (\z -> vec3 x y z) zList) xs

                studs =
                    rows 0 [ -50, 50 ] (zs -170 170)
                        ++ rows 0 [ -30, 30 ] (zs -250 -150 ++ [ 150, 170 ])
                        ++ rows 0 [ -10, 10 ] (zs -290 -150 ++ [ 150, 170 ])
                        ++ rows 24 [ -30, -10, 10, 30 ] [ 210 ]
                        ++ rows 64 [ -30, -10, 10, 30 ] (zs -130 130)
            in
            Just
                (makePart "125c01.dat"
                    studs
                    []
                    [ boxOf -68 60 -228 68 89.32 177
                    , boxOf -68 -4 -341.32 68 60 -140
                    , boxOf -68 -4 -140 -40 60 180
                    , boxOf 40 -4 -140 68 60 180
                    , boxOf -40 -4 140 40 60 180
                    , boxOf -68 20 180 68 36 220
                    ]
                )

        "4000" ->
            -- Ladder 4 x 15.6 with pivot
            Just (makePart "4000.dat" [] [] [ boxOf -266 -21 -35 46 34 35 ])

        "4593" ->
            -- Hinge control stick
            Just (makePart "4593.dat" [] [] [ boxOf -4 -38 -4 4 4 4 ])

        "60601" ->
            -- Glass for window 1 x 2 x 2 (hidden; old models only): no boxes, so
            -- Health skips it instead of flagging the glass inside its frame
            Just (makePart "60601.dat" [] [] [])

        "60602" ->
            -- Glass for window 1 x 2 x 3 (hidden; old models only): no boxes
            Just (makePart "60602.dat" [] [] [])

        "4079" ->
            Just
                { part = "4079.dat"
                , connections =
                    [ studAt 1 (vec3 -10 0 -10)
                    , studAt 2 (vec3 10 0 -10)
                    , antiStudAt 10 (vec3 -10 8 -10)
                    , antiStudAt 11 (vec3 10 8 -10)
                    , antiStudAt 12 (vec3 -10 8 10)
                    , antiStudAt 13 (vec3 10 8 10)
                    , antiStudAt 14 (vec3 0 8 0)
                    ]
                , boundingBoxes =
                    [ { min = vec3 -20 -4 -20, max = vec3 20 8 20 }
                    , { min = vec3 -20 -40 12, max = vec3 20 0 25 }
                    ]
                }

        _ ->
            Nothing


{-| A 1 x 1 plate with a clip on its front. The clip point is the centre of the
held bar (0, 4, −20) and its normal is the bar axis (vertical), so a bar dragged
into the clip stands upright beside the plate instead of passing through it.
-}
makeClipPlate : String -> PartConnectivity
makeClipPlate pName =
    withConnections [ clipAt 20 (vec3 0 4 -20) (vec3 0 -1 0) ] (makeBrick 1 1 8 pName)


{-| A clip (`ClipMale`, 4 LDU bar) at the centre of the bar it holds, with its
normal along the held bar's axis. Clips and bars align by anti-parallel normals,
and a bar's normal runs along the bar, so this seats the bar inside the clip.
-}
clipAt : Int -> Vec3 -> Vec3 -> ConnectionPoint
clipAt id position barAxis =
    technicAt id (ClipMale { width = 4.0 }) position barAxis


{-| A bar connection point (`BarFemale`, 4 LDU diameter) at `position` with its
axis along `barAxis`.
-}
barAt : Int -> Vec3 -> Vec3 -> ConnectionPoint
barAt id position barAxis =
    technicAt id (BarFemale { diameter = 4.0 }) position barAxis


{-| A bar hole (`BarHole`, 4 LDU bar): the 3.2 mm bore of a hollow stud or a
closed ring, which a bar is pushed into. Like `clipAt`, the point is where a bar
point of the held bar sits, with the normal along the bore (sign-free). For a
blind bore that is 4 LDU above its floor, so a bar's end point (4 LDU from its
end, see `makeBar`) seats the bar on the floor; a stud-only bore (4 deep) puts
it at the stud's top. Through bores use their middle.
-}
barHoleAt : Int -> Vec3 -> Vec3 -> ConnectionPoint
barHoleAt id position boreAxis =
    technicAt id (BarHole { diameter = 4.0 }) position boreAxis


{-| One half of a hinge, turntable or ball joint: the point on the rotation axis
(the pivot), `axis` along it (sign-free for hinges; a turntable's faces the
mating half) and `towardBody` the 0° reference across it.
-}
hingeAt : Int -> ConnectionType -> Vec3 -> Vec3 -> Vec3 -> ConnectionPoint
hingeAt id connType position axis towardBody =
    { id = id
    , connType = connType
    , localPosition = position
    , normal = axis
    , tangent = towardBody
    }


{-| Chain 5 Links (92338): an end piece (30104k01) at each end, 100 LDU apart
along Z. Each has a hollow stud on top (`stud2a` at y 0) and a stud tube under
it (`stud4a`, open at y 8); the hollow stud's 3.2 mm bore (y −4..0, then the
tube's) holds a bar along Y right through (`BarHole` in the stud's middle). Boxes: the lowest middle links first (they sag to `bottom`), then
the two end pieces (y -4..8).
-}
chain5Links : String -> Float -> PartConnectivity
chain5Links partName bottom =
    withConnections
        [ barHoleAt 40 (vec3 0 -2 0) (vec3 0 -1 0)
        , barHoleAt 41 (vec3 0 -2 100) (vec3 0 -1 0)
        ]
        (makePart partName
            [ vec3 0 0 0, vec3 0 0 100 ]
            [ vec3 0 8 0, vec3 0 8 100 ]
            (if bottom > 8 then
                [ boxOf -5.5 -4 8 5.5 bottom 92, boxOf -8 -4 -8 8 8 8, boxOf -8 -4 92 8 8 108 ]

             else
                [ boxOf -8 -4 -8 8 8 108 ]
            )
        )


{-| Car steering stand and wheel (3829c01; 3829 is an alias): a 1 x 2 base whose
stud3 post sits at (0, 8, 0), so only the two end cells take a stud.
-}
steeringStand : String -> PartConnectivity
steeringStand partName =
    { part = partName
    , connections =
        [ antiStudAt 1 (vec3 -10 8 0)
        , antiStudAt 2 (vec3 10 8 0)
        ]
    , boundingBoxes = [ boxOf -20 -38 -10 20 8 10 ]
    }


{-| Plate 1 x 2 with one centre stud (3794a/3794b): the underside's solid post
sits at (0, 8, 0), so only the two end cells take a stud.
-}
jumperPlate1x2WithPost : String -> PartConnectivity
jumperPlate1x2WithPost partName =
    { part = partName
    , connections =
        [ studAt 1 (vec3 0 0 0)
        , antiStudAt 101 (vec3 -10 8 0)
        , antiStudAt 102 (vec3 10 8 0)
        ]
    , boundingBoxes = [ boxOf -20 -4 -10 20 8 10 ]
    }


{-| A connection point with an explicit type, position and normal; the tangent
is any axis perpendicular to the normal.
-}
technicAt : Int -> ConnectionType -> Vec3 -> Vec3 -> ConnectionPoint
technicAt id connType position normal =
    { id = id
    , connType = connType
    , localPosition = position
    , normal = normal
    , tangent =
        if abs (Vec3.getY normal) > 0.7 then
            vec3 1 0 0

        else
            vec3 0 1 0
    }


{-| A vertical axle hole (along Y) centred at (0, `centreY`, 0) and `length`
LDU long, as three points with ids from `startId`: the centre, the bottom
entrance (normal +Y) and the top entrance (normal −Y), the same triple as the
horizontal holes of `makeAxleHolePoints`.
-}
verticalAxleHole : Int -> Float -> Float -> List ConnectionPoint
verticalAxleHole startId centreY length =
    let
        hole =
            TechnicAxleFemale { length = length }
    in
    [ technicAt startId hole (vec3 0 centreY 0) (vec3 0 1 0)
    , technicAt (startId + 1) hole (vec3 0 (centreY + length / 2) 0) (vec3 0 1 0)
    , technicAt (startId + 2) hole (vec3 0 (centreY - length / 2) 0) (vec3 0 -1 0)
    ]


{-| A part with `extra` connection points added to `base`'s.
-}
withConnections : List ConnectionPoint -> PartConnectivity -> PartConnectivity
withConnections extra base =
    { base | connections = base.connections ++ extra }


{-| A part from explicit stud and anti-stud positions: studs get ids 1…,
anti-studs ids 100…. The FIRST box drives drag collisions and where a freshly
added part rests (until its mesh is built), so it must reach the part's real
bottom; Health checks every box.
-}
makePart : String -> List Vec3 -> List Vec3 -> List BoundingBox3D -> PartConnectivity
makePart partName studs antiStuds boxes =
    { part = partName
    , connections =
        List.indexedMap (\idx position -> studAt (idx + 1) position) studs
            ++ List.indexedMap (\idx position -> antiStudAt (idx + 100) position) antiStuds
    , boundingBoxes = boxes
    }


{-| A box from its min and max corners.
-}
boxOf : Float -> Float -> Float -> Float -> Float -> Float -> BoundingBox3D
boxOf minX minY minZ maxX maxY maxZ =
    { min = vec3 minX minY minZ, max = vec3 maxX maxY maxZ }


{-| Studs on a 2 x 2 grid at Y = 0.
-}
grid2x2Studs : List Vec3
grid2x2Studs =
    grid2x2At 0


{-| Positions on a 2 x 2 grid (±10, ±10) at height `y`.
-}
grid2x2At : Float -> List Vec3
grid2x2At y =
    [ vec3 -10 y -10, vec3 10 y -10, vec3 -10 y 10, vec3 10 y 10 ]


{-| Anti-studs of the 2 x 2 corner slopes 3045/3046, whose origin is a corner stud.
-}
cornerSlopeAntiStuds : List Vec3
cornerSlopeAntiStuds =
    [ vec3 0 24 0, vec3 20 24 0, vec3 0 24 -20, vec3 20 24 -20 ]


{-| The two pin holes of the panel fairings 32527/32528, along Z.
-}
fairingPinHoles : List ConnectionPoint
fairingPinHoles =
    [ technicAt 1 (TechnicPinFemale { length = 20 }) (vec3 0 -30 -20) (vec3 0 0 1)
    , technicAt 2 (TechnicPinFemale { length = 20 }) (vec3 0 -50 -20) (vec3 0 0 1)
    ]


{-| An inverted slope `width` studs along X and `depth` studs toward −Z: studs on
the full top grid (z = 0, −20, …), anti-studs only on the back row (z = 0) where
the flat bottom is. The empty space under the overhang is inside the box.
-}
makeInvertedSlope : Int -> Int -> String -> PartConnectivity
makeInvertedSlope width depth partName =
    let
        halfW =
            toFloat width * 10.0

        xs =
            centeredPitch width

        zs =
            List.map (\j -> -20.0 * toFloat j) (List.range 0 (depth - 1))
    in
    makePart partName
        (List.concatMap (\x -> List.map (\z -> vec3 x 0 z) zs) xs)
        (List.map (\x -> vec3 x 24 0) xs)
        [ boxOf -halfW -4 (10 - 20 * toFloat depth) halfW 24 10 ]


{-| A bar `n` studs long along +Y from its origin at one end (Y 0 to 20n), so a
fresh add stands it upright. Bar points (`BarFemale`, 4 LDU) sit at 1-stud steps
(Y 10, 30, …, 20n − 10) plus 4 LDU from each end (Y 4 and 20n − 4), so a bar in a
ground-level clip can seat with its end flush on the ground.
-}
makeBar : Int -> String -> PartConnectivity
makeBar n partName =
    let
        len =
            20.0 * toFloat n

        ys =
            4 :: List.map (\i -> 10.0 + 20.0 * toFloat i) (List.range 0 (n - 1)) ++ [ len - 4 ]
    in
    { part = partName
    , connections =
        List.indexedMap
            (\idx y ->
                { id = idx + 1
                , connType = BarFemale { diameter = 4.0 }
                , localPosition = vec3 0 y 0
                , normal = vec3 0 1 0
                , tangent = vec3 1 0 0
                }
            )
            ys
    , boundingBoxes = [ boxOf -4 0 -4 4 len 4 ]
    }


{-| A baseplate `length` x `width` studs: studs only (no anti-studs, so stud ids
1… never clash with anti-stud ids from 100), box from Y −4 (studs) to 4.
-}
makeBaseplate : Int -> Int -> String -> PartConnectivity
makeBaseplate length width partName =
    let
        halfL =
            toFloat length * 10.0

        halfW =
            toFloat width * 10.0
    in
    makePart partName
        (List.concatMap (\x -> List.map (\z -> vec3 x 0 z) (centeredPitch width)) (centeredPitch length))
        []
        [ boxOf -halfL -4 -halfW halfL 4 halfW ]


{-| Baseplate 32 x 32 (3811), built once.
-}
baseplate32x32 : PartConnectivity
baseplate32x32 =
    makeBaseplate 32 32 "3811.dat"


{-| Baseplate 16 x 16 (3867), built once.
-}
baseplate16x16 : PartConnectivity
baseplate16x16 =
    makeBaseplate 16 16 "3867.dat"


{-| An upward stud (normal −Y in LDraw's Y-down space) at `position`.
-}
studAt : Int -> Vec3 -> ConnectionPoint
studAt id position =
    { id = id
    , connType = Stud
    , localPosition = position
    , normal = vec3 0 -1 0
    , tangent = vec3 1 0 0
    }


{-| A downward anti-stud (normal +Y) at `position`.
-}
antiStudAt : Int -> Vec3 -> ConnectionPoint
antiStudAt id position =
    { id = id
    , connType = AntiStud
    , localPosition = position
    , normal = vec3 0 1 0
    , tangent = vec3 1 0 0
    }


{-| Side studs (SNOT): each is the stud's base on the part's face and its outward
normal. Ids start at 200 so they never clash with `makeBrick`'s.
-}
sideStudPoints : List ( Vec3, Vec3 ) -> List ConnectionPoint
sideStudPoints studs =
    List.indexedMap
        (\idx ( position, normal ) ->
            { id = 200 + idx
            , connType = Stud
            , localPosition = position
            , normal = normal
            , tangent = vec3 0 1 0
            }
        )
        studs


{-| A part with extra side studs (see `sideStudPoints`). Its box is unchanged:
side studs protrude past the body, and `effectiveEnvelope` leaves them out anyway.
-}
withSideStuds : List ( Vec3, Vec3 ) -> PartConnectivity -> PartConnectivity
withSideStuds studs base =
    { base | connections = base.connections ++ sideStudPoints studs }


{-| A tile: a plate's anti-studs underneath (8 LDU down) and no studs on top, so
its box starts at Y = 0 with no stud protrusion.
-}
makeTile : Int -> Int -> String -> PartConnectivity
makeTile length width partName =
    let
        plate =
            makeBrick length width 8 partName

        antiStuds =
            List.filter (\c -> c.connType == AntiStud) plate.connections

        box =
            List.head plate.boundingBoxes
                |> Maybe.map (\b -> { b | min = vec3 (Vec3.getX b.min) 0 (Vec3.getZ b.min) })
                |> Maybe.withDefault { min = vec3 -10 0 -10, max = vec3 10 8 10 }
    in
    { plate | connections = antiStuds, boundingBoxes = [ box ] }


{-| A bracket with length `length` along X: a plate (studs at Y = 0, anti-studs at Y = 8) with a
vertical plate along its front edge (Z −14 to −10) carrying `sideStuds`.
`minY` and `maxY` are the vertical extent of the whole part.
-}
makeBracket : Int -> String -> { minY : Float, maxY : Float } -> List ( Vec3, Vec3 ) -> PartConnectivity
makeBracket length partName extent sideStuds =
    let
        halfL =
            toFloat length * 10.0

        plate =
            makeBrick length 1 8 partName
    in
    { plate
        | connections = plate.connections ++ sideStudPoints sideStuds
        , boundingBoxes = [ { min = vec3 -halfL extent.minY -14, max = vec3 halfL extent.maxY 10 } ]
    }


{-| Centered 20 LDU pitch coordinates for `count` studs or modules.
For count = 1, returns [ 0.0 ].
For count = 2, returns [ -10.0, 10.0 ].
-}
centeredPitch : Int -> List Float
centeredPitch count =
    List.map (\i -> -10.0 * toFloat count + 10.0 + toFloat i * 20.0) (List.range 0 (count - 1))


{-| Procedurally generate connectivity descriptor for a double-ended Technic pin.
`len` is the half-extent along Z (10.0 for 2L pins, 15.0 for 3L pins) or pin length (30.0).
`friction` indicates whether the pin has friction ridges.
-}
makeTechnicPin : Float -> Bool -> String -> PartConnectivity
makeTechnicPin len friction partName =
    let
        ( halfExtent, pegCenter, connLength ) =
            if len >= 12.0 then
                ( 30.0, 20.0, 30.0 )

            else
                ( 20.0, 10.0, 20.0 )

        baseConnections =
            [ { id = 1
              , connType = TechnicPinMale { length = connLength, friction = friction }
              , localPosition = vec3 pegCenter 0 0
              , normal = vec3 1 0 0
              , tangent = vec3 0 1 0
              }
            , { id = 2
              , connType = TechnicPinMale { length = connLength, friction = friction }
              , localPosition = vec3 -pegCenter 0 0
              , normal = vec3 -1 0 0
              , tangent = vec3 0 1 0
              }
            ]

        connections =
            if len >= 12.0 then
                baseConnections
                    ++ [ { id = 3
                         , connType = TechnicPinMale { length = connLength, friction = friction }
                         , localPosition = vec3 0 0 0
                         , normal = vec3 1 0 0
                         , tangent = vec3 0 1 0
                         }
                       ]

            else
                baseConnections

        bbox =
            [ { min = vec3 -halfExtent -8 -8, max = vec3 halfExtent 8 8 } ]
    in
    { part = partName
    , connections = connections
    , boundingBoxes = bbox
    }


makeBrick : Int -> Int -> Float -> String -> PartConnectivity
makeBrick length width height partName =
    let
        halfL =
            toFloat length * 10.0

        halfW =
            toFloat width * 10.0

        xCoords =
            centeredPitch length

        zCoords =
            centeredPitch width

        studPositions =
            List.concatMap (\x -> List.map (\z -> ( x, z )) zCoords) xCoords

        studPoints =
            List.indexedMap
                (\idx ( x, z ) -> studAt (idx + 1) (vec3 x 0 z))
                studPositions

        antiStudPoints =
            List.indexedMap
                (\idx ( x, z ) -> antiStudAt (idx + 100) (vec3 x height z))
                studPositions

        allConnections =
            studPoints ++ antiStudPoints

        bbox =
            { min = vec3 -halfL -4 -halfW
            , max = vec3 halfL height halfW
            }
    in
    { part = partName
    , connections = allConnections
    , boundingBoxes = [ bbox ]
    }


makeJumperPlate1x2 : String -> PartConnectivity
makeJumperPlate1x2 partName =
    { part = partName
    , connections =
        [ studAt 1 (vec3 0 0 0)
        , antiStudAt 101 (vec3 -10 8 0)
        , antiStudAt 102 (vec3 10 8 0)
        , antiStudAt 103 (vec3 0 8 0)
        ]
    , boundingBoxes = [ { min = vec3 -20 -4 -10, max = vec3 20 8 10 } ]
    }


makeJumperPlate2x2 : String -> PartConnectivity
makeJumperPlate2x2 partName =
    { part = partName
    , connections =
        [ studAt 1 (vec3 0 0 0)
        , antiStudAt 101 (vec3 -10 8 -10)
        , antiStudAt 102 (vec3 10 8 -10)
        , antiStudAt 103 (vec3 -10 8 10)
        , antiStudAt 104 (vec3 10 8 10)
        , antiStudAt 105 (vec3 0 8 0)
        ]
    , boundingBoxes = [ { min = vec3 -20 -4 -20, max = vec3 20 8 20 } ]
    }


{-| Procedurally generate connectivity descriptor for a standard LDraw slope brick.
`width` is in studs along X, `depth` is in studs along -Z (`frontZ = 10 - depth * 20`),
and `height` is the vertical height in LDU (typically 24).

Top studs form a single row along X at Z = 0, Y = 0 (studs from `-halfW + 10` to `halfW - 10`).
Anti-studs form a full grid of `width` × `depth` anti-studs at Y = height,
X from `-halfW + 10` to `halfW - 10`, Z in `{0, -20, ..., -(depth - 1) * 20}`.
Bounding box: min = vec3 -halfW -4 frontZ, max = vec3 halfW height 10.

-}
makeSlope : Int -> Int -> Float -> String -> PartConnectivity
makeSlope width depth height partName =
    let
        halfW =
            toFloat width * 10.0

        frontZ =
            10.0 - toFloat depth * 20.0

        xCoords =
            List.map (\i -> -halfW + 10.0 + toFloat i * 20.0) (List.range 0 (width - 1))

        zCoords =
            List.map (\j -> -(toFloat j) * 20.0) (List.range 0 (depth - 1))

        studPoints =
            List.indexedMap
                (\idx x ->
                    { id = idx + 1
                    , connType = Stud
                    , localPosition = vec3 x 0 0
                    , normal = vec3 0 -1 0
                    , tangent = vec3 1 0 0
                    }
                )
                xCoords

        antiStudPositions =
            List.concatMap (\x -> List.map (\z -> ( x, z )) zCoords) xCoords

        antiStudPoints =
            List.indexedMap
                (\idx ( x, z ) ->
                    { id = idx + 100
                    , connType = AntiStud
                    , localPosition = vec3 x height z
                    , normal = vec3 0 1 0
                    , tangent = vec3 1 0 0
                    }
                )
                antiStudPositions

        allConnections =
            studPoints ++ antiStudPoints

        bbox =
            { min = vec3 -halfW -4 frontZ
            , max = vec3 halfW height 10
            }
    in
    { part = partName
    , connections = allConnections
    , boundingBoxes = [ bbox ]
    }


{-| Procedurally generate connectivity descriptor for a Technic axle of given length in studs.
Each stud center along the axle has a connection point.
-}
makeAxle : Int -> String -> PartConnectivity
makeAxle studs partName =
    let
        halfL =
            toFloat studs * 10.0

        totalLen =
            toFloat studs * 20.0

        connections =
            List.range 0 (studs - 1)
                |> List.map
                    (\i ->
                        let
                            x =
                                -10.0 * toFloat studs + 10.0 + toFloat i * 20.0
                        in
                        { id = i + 1
                        , connType = TechnicAxleMale { length = totalLen }
                        , localPosition = vec3 x 0 0
                        , normal = vec3 1 0 0
                        , tangent = vec3 0 1 0
                        }
                    )

        bbox =
            { min = vec3 -halfL -6 -6
            , max = vec3 halfL 6 6
            }
    in
    { part = partName
    , connections = connections
    , boundingBoxes = [ bbox ]
    }


{-| An axle `studs` long with a stop at its +X end (±8 across, 2 LDU long),
which is a second box.
-}
makeAxleWithStop : Int -> String -> PartConnectivity
makeAxleWithStop studs partName =
    let
        axle =
            makeAxle studs partName

        halfL =
            toFloat studs * 10.0
    in
    { axle | boundingBoxes = axle.boundingBoxes ++ [ boxOf (halfL - 2) -8 -8 halfL 8 8 ] }


{-| Procedurally generate connection points for a female axle hole with given center, half-thickness, and base ID.
Generates center (dz=0), front entrance (dz=halfThick), and back entrance (dz=-halfThick) points.
-}
makeAxleHolePoints : Int -> Float -> Vec3 -> List ConnectionPoint
makeAxleHolePoints startId halfThick center =
    [ { id = startId
      , connType = TechnicAxleFemale { length = halfThick * 2.0 }
      , localPosition = center
      , normal = vec3 0 0 1
      , tangent = vec3 1 0 0
      }
    , { id = startId + 1
      , connType = TechnicAxleFemale { length = halfThick * 2.0 }
      , localPosition = Vec3.add center (vec3 0 0 halfThick)
      , normal = vec3 0 0 1
      , tangent = vec3 1 0 0
      }
    , { id = startId + 2
      , connType = TechnicAxleFemale { length = halfThick * 2.0 }
      , localPosition = Vec3.add center (vec3 0 0 -halfThick)
      , normal = vec3 0 0 -1
      , tangent = vec3 1 0 0
      }
    ]


{-| Procedurally generate connectivity descriptor for a Technic gear with given pitch radius and thickness.
Center axle hole at (0, 0, 0) with center, front entrance, and back entrance points.
-}
makeGear : Float -> Float -> String -> PartConnectivity
makeGear radius thickness partName =
    let
        halfThick =
            thickness / 2.0

        connections =
            makeAxleHolePoints 1 halfThick (vec3 0 0 0)

        boundingBoxes =
            if radius <= 8.0 || halfThick <= 5.0 then
                [ { min = vec3 -radius -radius -halfThick
                  , max = vec3 radius radius halfThick
                  }
                ]

            else
                [ { min = vec3 -8.0 -8.0 -halfThick
                  , max = vec3 8.0 8.0 halfThick
                  }
                , { min = vec3 -radius -radius -5.0
                  , max = vec3 radius radius 5.0
                  }
                ]
    in
    { part = partName
    , connections = connections
    , boundingBoxes = boundingBoxes
    }


{-| Connectivity for a thin gear whose body does not span the usual ±10 LDU
around its origin, such as the single bevel gears 6589 and 4143.

The axle-hole connection points stay at ±10 exactly as `makeGear radius 20`
places them, so axle placement does not change. Only the bounding boxes follow
the real part: first a hub box (±8 LDU across, over the whole `body` z span),
then a box of the given radius over the `teeth` z band. The hub box comes
first because the studio's snap and drag collision checks use only the first
box. With the old symmetric ±10 hub, two such gears at right angles on
crossing axles overlap by about 1–2 LDU. `isSnapColliding` never checks the
dragged part against the snap target itself, so this matters for other parts
near the pair (and for overlap reports), not for the snap onto the partner.

-}
makeGearSpan : Float -> { zMin : Float, zMax : Float } -> { zMin : Float, zMax : Float } -> String -> PartConnectivity
makeGearSpan radius body teeth partName =
    { part = partName
    , connections = makeAxleHolePoints 1 10.0 (vec3 0 0 0)
    , boundingBoxes =
        [ { min = vec3 -8.0 -8.0 body.zMin
          , max = vec3 8.0 8.0 body.zMax
          }
        , { min = vec3 -radius -radius teeth.zMin
          , max = vec3 radius radius teeth.zMax
          }
        ]
    }


{-| Procedurally generate connection points for pin holes in a gear given 2D (x, y) coordinates.
Generates center (z=0), front entrance (z=10), and back entrance (z=-10) points for each hole.
-}
makeGearPinHoles : Int -> List ( Float, Float ) -> List ConnectionPoint
makeGearPinHoles startId coords =
    coords
        |> List.indexedMap
            (\i ( x, y ) ->
                let
                    baseId =
                        startId + i * 3
                in
                [ { id = baseId
                  , connType = TechnicPinFemale { length = 20.0 }
                  , localPosition = vec3 x y 0
                  , normal = vec3 0 0 1
                  , tangent = vec3 1 0 0
                  }
                , { id = baseId + 1
                  , connType = TechnicPinFemale { length = 20.0 }
                  , localPosition = vec3 x y 10
                  , normal = vec3 0 0 1
                  , tangent = vec3 1 0 0
                  }
                , { id = baseId + 2
                  , connType = TechnicPinFemale { length = 20.0 }
                  , localPosition = vec3 x y -10
                  , normal = vec3 0 0 -1
                  , tangent = vec3 1 0 0
                  }
                ]
            )
        |> List.concat


makeTechnicBrick : Int -> String -> PartConnectivity
makeTechnicBrick studs partName =
    let
        base =
            makeBrick studs 1 24 partName

        holePoints =
            List.range 0 (studs - 2)
                |> List.concatMap
                    (\i ->
                        let
                            x =
                                -10.0 * toFloat (studs - 2) + toFloat i * 20.0

                            baseId =
                                200 + i * 3
                        in
                        [ { id = baseId
                          , connType = TechnicPinFemale { length = 20.0 }
                          , localPosition = vec3 x 10 0
                          , normal = vec3 0 0 1
                          , tangent = vec3 1 0 0
                          }
                        , { id = baseId + 1
                          , connType = TechnicPinFemale { length = 20.0 }
                          , localPosition = vec3 x 10 10
                          , normal = vec3 0 0 1
                          , tangent = vec3 1 0 0
                          }
                        , { id = baseId + 2
                          , connType = TechnicPinFemale { length = 20.0 }
                          , localPosition = vec3 x 10 -10
                          , normal = vec3 0 0 -1
                          , tangent = vec3 1 0 0
                          }
                        ]
                    )
    in
    { base | connections = base.connections ++ holePoints }


makeLiftarm : Int -> String -> PartConnectivity
makeLiftarm studs partName =
    let
        halfL =
            toFloat studs * 10.0

        connections =
            List.range 0 (studs - 1)
                |> List.concatMap
                    (\i ->
                        let
                            z =
                                -10.0 * toFloat (studs - 1) + toFloat i * 20.0

                            baseId =
                                i * 3 + 1
                        in
                        [ { id = baseId
                          , connType = TechnicPinFemale { length = 20.0 }
                          , localPosition = vec3 0 0 z
                          , normal = vec3 0 1 0
                          , tangent = vec3 0 0 1
                          }
                        , { id = baseId + 1
                          , connType = TechnicPinFemale { length = 20.0 }
                          , localPosition = vec3 0 10 z
                          , normal = vec3 0 1 0
                          , tangent = vec3 0 0 1
                          }
                        , { id = baseId + 2
                          , connType = TechnicPinFemale { length = 20.0 }
                          , localPosition = vec3 0 -10 z
                          , normal = vec3 0 -1 0
                          , tangent = vec3 0 0 1
                          }
                        ]
                    )

        bbox =
            { min = vec3 -10 -10 -halfL
            , max = vec3 10 10 halfL
            }
    in
    { part = partName
    , connections = connections
    , boundingBoxes = [ bbox ]
    }


{-| Procedurally generate connectivity descriptor for a wheel rim.
Center is at (0, 0, 0) with axis Z.
If isAxleHole is True, creates TechnicAxleFemale points;
if False, creates a single TechnicPinFemale point at z = min 10 halfThick on the inner face (normal = +Z).
Also includes a concentric WheelRim connection point at (0, 0, 0).
-}
makeWheelRim : Bool -> Float -> Float -> Float -> String -> PartConnectivity
makeWheelRim isAxleHole thickness radius tireDiameter partName =
    let
        halfThick =
            thickness / 2.0

        centerPoints =
            if isAxleHole then
                makeAxleHolePoints 1 halfThick (vec3 0 0 0)

            else
                [ { id = 1
                  , connType = TechnicPinFemale { length = thickness }
                  , localPosition = vec3 0 0 -(min 10.0 halfThick)
                  , normal = vec3 0 0 1
                  , tangent = vec3 1 0 0
                  }
                ]

        tirePoint =
            { id = 100
            , connType = WheelRim { diameter = tireDiameter }
            , localPosition = vec3 0 0 0
            , normal = vec3 0 0 1
            , tangent = vec3 1 0 0
            }

        connections =
            tirePoint :: centerPoints

        boundingBoxes =
            [ { min = vec3 -radius -radius -halfThick
              , max = vec3 radius radius halfThick
              }
            ]
    in
    { part = partName
    , connections = connections
    , boundingBoxes = boundingBoxes
    }


{-| A wheel rim of `radius` spanning `zMin`..`zMax` along its axle (Z), with the
`WheelRim` point for tyres of `tireDiameter` and the given hub hole points.
-}
wheelRim : Float -> Float -> Float -> Float -> List ConnectionPoint -> String -> PartConnectivity
wheelRim radius zMin zMax tireDiameter holes partName =
    { part = partName
    , connections =
        { id = 100
        , connType = WheelRim { diameter = tireDiameter }
        , localPosition = vec3 0 0 0
        , normal = vec3 0 0 1
        , tangent = vec3 1 0 0
        }
            :: holes
    , boundingBoxes = [ boxOf -radius -radius zMin radius radius zMax ]
    }


{-| Wheel rim 12 x 11 (6014b; 6014 is an alias): r13, z -20..8, with a
wheel-pin hole (`wpinhol2`) centred at z 4.25, 7.5 LDU long.
-}
rim6014 : String -> PartConnectivity
rim6014 partName =
    wheelRim 13 -20 8 27 [ technicAt 1 (TechnicPinFemale { length = 7.5 }) (vec3 0 0 4.25) (vec3 0 0 1) ] partName


{-| `pc` with every box's Z range set to `z0`..`z1` (parts that are not
symmetric along their axle).
-}
spanZ : Float -> Float -> PartConnectivity -> PartConnectivity
spanZ z0 z1 pc =
    { pc | boundingBoxes = List.map (\b -> { min = vec3 (Vec3.getX b.min) (Vec3.getY b.min) z0, max = vec3 (Vec3.getX b.max) (Vec3.getY b.max) z1 }) pc.boundingBoxes }


{-| Procedurally generate connectivity descriptor for a tire: `makeTire thickness
outerR boreR tireDiameter`. Center is at (0, 0, 0) with axis Z.
Uses 4 hollow ring wall bounding boxes surrounding the central bore [-boreR, boreR] x [-boreR, boreR]
(the radius of the rims the tyre fits) so the rim, axles, pins, bushes, and wheel holders passing
through the center never collide with the tire.
-}
makeTire : Float -> Float -> Float -> Float -> String -> PartConnectivity
makeTire thickness outerR boreR tireDiameter partName =
    let
        halfThick =
            thickness / 2.0

        innerR =
            boreR

        connections =
            [ { id = 1
              , connType = WheelTire { diameter = tireDiameter }
              , localPosition = vec3 0 0 0
              , normal = vec3 0 0 1
              , tangent = vec3 1 0 0
              }
            ]

        boundingBoxes =
            [ { min = vec3 -outerR -outerR -halfThick, max = vec3 -innerR outerR halfThick }
            , { min = vec3 innerR -outerR -halfThick, max = vec3 outerR outerR halfThick }
            , { min = vec3 -innerR -outerR -halfThick, max = vec3 innerR -innerR halfThick }
            , { min = vec3 -innerR innerR -halfThick, max = vec3 innerR outerR halfThick }
            ]
    in
    { part = partName
    , connections = connections
    , boundingBoxes = boundingBoxes
    }
