module Gear.Joint exposing
    ( JointType(..)
    , MechanicalJoint
    , alignLinkage
    , alignLinkageAngle
    , alignLinkageCoupler
    , defaultSnapAngle
    , detectJoints
    , detectJointsAcross
    , detectJointsBetween
    , hingeAxis
    , isBallSocketPart
    , isHingePart
    , isPinPart
    , isTurntablePart
    , pivotTransform
    , snapAngle
    )

{-| Mechanical joint and hinge detection, pivot transforms, and linkage alignment.

Joints come from the parts' connection points (`LDraw.Connectivity`): two
placements form a joint where a hinge, turntable or ball point of one is mated
with the matching half of the other (`Connectivity.rotationalJoint`), or where a
Technic pin point coincides with a pin hole point. The pivot is the shared point
and the axis its world normal, so hinges turning about any local axis (X for
3937 / 3938, Y for the 2429 / 2430 swivel, Z for finger and click hinge plates)
are found wherever their halves sit. Provides analytical linkage solvers for
closing 1-DOF kinematic loops.

-}

import Dict exposing (Dict)
import LDraw.Connectivity as Connectivity exposing (BallSize, ConnectionPoint, ConnectionType(..), HingeStyle(..), RotationalJoint(..), WorldConnectionPoint)
import LDraw.Document exposing (Placement)
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Set exposing (Set)


{-| The kinematic degree of freedom and constraints of a physical joint.
-}
type JointType
    = RevoluteJoint { axis : Vec3, limits : Maybe ( Float, Float ) }
    | PrismaticJoint { axis : Vec3, travel : ( Float, Float ) }
    | SphericalJoint { coneLimit : Float }


{-| A detected mechanical joint between two placements in a model. `pinOnly`
is True for a plain Technic pin in a pin hole (no hinge, turntable or ball
between the two): a pinned part usually has more than one such joint, so the
studio's rotate tool does not offer it as the part's single joint arc.
-}
type alias MechanicalJoint =
    { id : Int
    , parentPlacementId : Int
    , childPlacementId : Int
    , pivotWorld : Vec3
    , jointType : JointType
    , currentAngle : Float
    , pinOnly : Bool
    }


{-| The connection points of a part (by file name; moved names follow their
alias) that can form a joint: hinge, turntable and ball halves, pins and pin holes.
-}
jointPoints : String -> List ConnectionPoint
jointPoints name =
    case Connectivity.knownCatalogPart name of
        Just conn ->
            List.filter (\p -> Connectivity.isRotational p.connType || isPinType p.connType) conn.connections

        Nothing ->
            []


isPinType : ConnectionType -> Bool
isPinType connType =
    case connType of
        TechnicPinMale _ ->
            True

        TechnicPinFemale _ ->
            True

        _ ->
            False


hasPoint : (ConnectionType -> Bool) -> String -> Bool
hasPoint predicate name =
    case Connectivity.knownCatalogPart name of
        Just conn ->
            List.any (.connType >> predicate) conn.connections

        Nothing ->
            False


{-| Whether a part has a turntable half (`TurntableTop` / `TurntableBase`).
-}
isTurntablePart : String -> Bool
isTurntablePart =
    hasPoint
        (\t ->
            case t of
                TurntableTop _ ->
                    True

                TurntableBase _ ->
                    True

                _ ->
                    False
        )


{-| Whether a part has a hinge half (`HingeMale` / `HingeFemale`).
-}
isHingePart : String -> Bool
isHingePart =
    hasPoint (\t -> hingeStyleOf t /= Nothing)


{-| Whether a part has a Technic pin or pin hole.
-}
isPinPart : String -> Bool
isPinPart =
    hasPoint isPinType


{-| Whether a part has a ball or a ball socket.
-}
isBallSocketPart : String -> Bool
isBallSocketPart =
    hasPoint
        (\t ->
            case t of
                BallMale _ ->
                    True

                BallSocketFemale _ ->
                    True

                _ ->
                    False
        )


hingeStyleOf : ConnectionType -> Maybe HingeStyle
hingeStyleOf connType =
    case connType of
        HingeMale style ->
            Just style

        HingeFemale style ->
            Just style

        _ ->
            Nothing


{-| The world-space unit rotation axis of a placement's first joint point
(hinge, turntable, ball or pin), or world Y when it has none.
-}
hingeAxis : Placement -> Vec3
hingeAxis placement =
    let
        rotationalFirst =
            jointPoints placement.part
                |> List.sortBy
                    (\p ->
                        if Connectivity.isRotational p.connType then
                            0

                        else
                            1
                    )
    in
    case rotationalFirst of
        p :: _ ->
            Connectivity.transformDirection placement.matrix p.normal

        [] ->
            vec3 0 1 0


{-| Default angle snapping step in radians: 22.5° for click hinges (they click
in 22.5° steps), 15° otherwise. Finger and brick hinges, swivels, turntables,
balls and pins turn freely, so they get the finer general step; before the
connection-point rewrite every hinge used 22.5°, which matched only the
click hinges.
-}
defaultSnapAngle : String -> Float
defaultSnapAngle partName =
    if hasPoint (\t -> hingeStyleOf t == Just ClickHinge) partName then
        degrees 22.5

    else
        degrees 15


{-| Round an angle in radians to the nearest multiple of `stepRadians`.
-}
snapAngle : Float -> Float -> Float
snapAngle stepRadians angle =
    if stepRadians <= 0 then
        angle

    else
        toFloat (round (angle / stepRadians)) * stepRadians


{-| Rotation transform around an arbitrary pivot point and unit axis.
-}
pivotTransform : Vec3 -> Vec3 -> Float -> Mat4
pivotTransform pivot axis radians =
    let
        len =
            Vec3.length axis

        unitAxis =
            if len < 0.0001 then
                vec3 0 1 0

            else
                Vec3.scale (1 / len) axis
    in
    Mat4.mul
        (Mat4.mul (Mat4.makeTranslate pivot) (Mat4.makeRotate radians unitAxis))
        (Mat4.makeTranslate (Vec3.negate pivot))


{-| Detect if two placements form a mechanical joint: mated hinge, turntable or
ball halves (see the module doc), else a pin seated in a pin hole (coinciding
points, parallel axes). `parentPlacementId` is the first placement's.
-}
detectJointsBetween : Placement -> Placement -> Maybe MechanicalJoint
detectJointsBetween p1 p2 =
    jointBetween ( p1, worldJointPoints jointPoints p1 ) ( p2, worldJointPoints jointPoints p2 )


worldJointPoints : (String -> List ConnectionPoint) -> Placement -> List WorldConnectionPoint
worldJointPoints pointsOf placement =
    List.map (Connectivity.transformPoint placement.matrix placement.id) (pointsOf placement.part)


{-| `jointPoints` looked up once per distinct part name of `placements`.
-}
jointPointsTable : List Placement -> String -> List ConnectionPoint
jointPointsTable placements =
    let
        table : Dict String (List ConnectionPoint)
        table =
            List.foldl
                (\p acc ->
                    if Dict.member p.part acc then
                        acc

                    else
                        Dict.insert p.part (jointPoints p.part) acc
                )
                Dict.empty
                placements
    in
    \name -> Dict.get name table |> Maybe.withDefault []


{-| Each placement with its world joint points; parts without any are skipped.
-}
withJointPoints : (String -> List ConnectionPoint) -> List Placement -> List ( Placement, List WorldConnectionPoint )
withJointPoints pointsOf placements =
    placements
        |> List.filter (\p -> not (List.isEmpty (pointsOf p.part)))
        |> List.map (\p -> ( p, worldJointPoints pointsOf p ))


jointBetween : ( Placement, List WorldConnectionPoint ) -> ( Placement, List WorldConnectionPoint ) -> Maybe MechanicalJoint
jointBetween ( p1, points1 ) ( p2, points2 ) =
    let
        pairs =
            List.concatMap (\a -> List.map (\b -> ( a, b )) points2) points1

        rotational =
            pairs
                |> List.filterMap
                    (\( a, b ) ->
                        Connectivity.rotationalJoint a b
                            |> Maybe.map (\kind -> ( a, jointTypeOf kind a.worldNormal ))
                    )
                |> List.head

        pinned =
            pairs
                |> List.filter (\( a, b ) -> pinSeated a b)
                |> List.head
                |> Maybe.map (\( a, _ ) -> ( a, RevoluteJoint { axis = a.worldNormal, limits = Nothing } ))

        make pinOnly ( point, jointType ) =
            { id = 0
            , parentPlacementId = p1.id
            , childPlacementId = p2.id
            , pivotWorld = point.worldPosition
            , jointType = jointType
            , currentAngle = 0.0
            , pinOnly = pinOnly
            }
    in
    case rotational of
        Just found ->
            Just (make False found)

        Nothing ->
            Maybe.map (make True) pinned


jointTypeOf : RotationalJoint -> Vec3 -> JointType
jointTypeOf kind axis =
    case kind of
        HingeJoint style ->
            RevoluteJoint { axis = axis, limits = hingeLimits style }

        TurntableJoint _ ->
            RevoluteJoint { axis = axis, limits = Nothing }

        BallJoint size ->
            SphericalJoint { coneLimit = ballCone size }


{-| Click and finger hinge plates turn all the way round (their halves are flat
plates); a hinge brick's top stops at a quarter turn each way; a swivel turns
freely.
-}
hingeLimits : HingeStyle -> Maybe ( Float, Float )
hingeLimits style =
    case style of
        ClickHinge ->
            Just ( -pi, pi )

        FingerHinge ->
            Just ( -pi, pi )

        BrickHinge ->
            Just ( -pi / 2, pi / 2 )

        SwivelHinge ->
            Nothing


ballCone : BallSize -> Float
ballCone _ =
    pi / 4


pinSeated : WorldConnectionPoint -> WorldConnectionPoint -> Bool
pinSeated a b =
    let
        pinAndHole =
            case ( a.connType, b.connType ) of
                ( TechnicPinMale _, TechnicPinFemale _ ) ->
                    True

                ( TechnicPinFemale _, TechnicPinMale _ ) ->
                    True

                _ ->
                    False
    in
    pinAndHole
        && Vec3.distance a.worldPosition b.worldPosition
        <= 1.0
        && abs (Vec3.dot a.worldNormal b.worldNormal)
        > 0.9


{-| Detect all mechanical joints between placements.
-}
detectJoints : List Placement -> List MechanicalJoint
detectJoints placements =
    let
        withPoints =
            withJointPoints (jointPointsTable placements) placements
                |> List.indexedMap Tuple.pair

        pairs =
            List.concatMap
                (\( i, a ) ->
                    List.filterMap
                        (\( j, b ) ->
                            if i < j then
                                jointBetween a b

                            else
                                Nothing
                        )
                        withPoints
                )
                withPoints
    in
    List.indexedMap (\idx joint -> { joint | id = idx }) pairs


{-| The joints between a placement whose id is in `ids` and one whose id is
not: what holds a selection to the rest of the model. Only those pairs are
compared (selected × rest, not every pair), and each part's joint points are
looked up once per name, so the rotate tool can ask on every frame. The parent
is the placement in `ids`; ids number the joints in order.
-}
detectJointsAcross : Set Int -> List Placement -> List MechanicalJoint
detectJointsAcross ids placements =
    let
        ( inside, outside ) =
            List.partition (\p -> Set.member p.id ids) placements

        pointsOf =
            jointPointsTable placements

        insidePoints =
            withJointPoints pointsOf inside
    in
    if List.isEmpty insidePoints then
        []

    else
        let
            outsidePoints =
                withJointPoints pointsOf outside
        in
        insidePoints
            |> List.concatMap (\a -> List.filterMap (jointBetween a) outsidePoints)
            |> List.indexedMap (\idx joint -> { joint | id = idx })


{-| Compute the exact angle in radians to rotate around `(pivot, axis)` to bring
`movingPoint` into directional alignment with `targetPoint`.
-}
alignLinkageAngle : Vec3 -> Vec3 -> Vec3 -> Vec3 -> Float
alignLinkageAngle pivot axis movingPoint targetPoint =
    let
        axisLen =
            Vec3.length axis

        u =
            if axisLen < 0.0001 then
                vec3 0 1 0

            else
                Vec3.scale (1 / axisLen) axis

        pm =
            Vec3.sub movingPoint pivot

        pt =
            Vec3.sub targetPoint pivot

        vm =
            Vec3.sub pm (Vec3.scale (Vec3.dot pm u) u)

        vt =
            Vec3.sub pt (Vec3.scale (Vec3.dot pt u) u)

        lenM =
            Vec3.length vm

        lenT =
            Vec3.length vt
    in
    if lenM < 0.0001 || lenT < 0.0001 then
        0.0

    else
        let
            nm =
                Vec3.scale (1 / lenM) vm

            nt =
                Vec3.scale (1 / lenT) vt

            cosA =
                clamp -1.0 1.0 (Vec3.dot nm nt)

            crossVec =
                Vec3.cross nm nt

            sinA =
                Vec3.dot crossVec u
        in
        atan2 sinA cosA


{-| Calculate the angle solutions required to close a linkage of known coupler length.
Returns `Just (angle1, angle2)` if a geometric solution exists, or `Nothing` if the
target cannot be reached.
-}
alignLinkageCoupler : Vec3 -> Vec3 -> Vec3 -> Vec3 -> Float -> Maybe ( Float, Float )
alignLinkageCoupler pivot axis movingPoint targetPoint couplerLength =
    let
        axisLen =
            Vec3.length axis

        u =
            if axisLen < 0.0001 then
                vec3 0 1 0

            else
                Vec3.scale (1 / axisLen) axis

        pm =
            Vec3.sub movingPoint pivot

        pt =
            Vec3.sub targetPoint pivot

        hM =
            Vec3.dot pm u

        hT =
            Vec3.dot pt u

        deltaH =
            abs (hM - hT)
    in
    if couplerLength + 0.000001 < deltaH then
        Nothing

    else
        let
            rpSquared =
                couplerLength * couplerLength - deltaH * deltaH

            rp =
                sqrt (max 0 rpSquared)

            vm =
                Vec3.sub pm (Vec3.scale hM u)

            vt =
                Vec3.sub pt (Vec3.scale hT u)

            lm =
                Vec3.length vm

            lt =
                Vec3.length vt
        in
        if lm < 0.0001 || lt < 0.0001 then
            Nothing

        else
            let
                cosGamma =
                    (lm * lm + lt * lt - rp * rp) / (2 * lm * lt)
            in
            if cosGamma < -1.000001 || cosGamma > 1.000001 then
                Nothing

            else
                let
                    gamma =
                        acos (clamp -1.0 1.0 cosGamma)

                    baseTheta =
                        alignLinkageAngle pivot axis movingPoint targetPoint
                in
                Just ( baseTheta + gamma, baseTheta - gamma )


{-| Returns the pivot transform matrix that swings `movingPoint` into alignment with `targetPoint`.
-}
alignLinkage : Vec3 -> Vec3 -> Vec3 -> Vec3 -> Mat4
alignLinkage pivot axis movingPoint targetPoint =
    let
        angle =
            alignLinkageAngle pivot axis movingPoint targetPoint
    in
    pivotTransform pivot axis angle
