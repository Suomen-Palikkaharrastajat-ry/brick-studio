module Studio.Health exposing
    ( Fix
    , FixReason(..)
    , Issue(..)
    , check
    , describe
    , describeIn
    , isTechnicJoined
    , plan
    , restudDelta
    )

{-| Build health for Brick Play's "Tidy up": which parts of a document sit off
the stud grid or inside another part, and the moves that put them right.

Only the main submodel is checked. Glued parts are included: they are obstacles
and supports, but are never moved.

`check` reports:

  - `Misaligned` — a stud-ruled part (`Connectivity.isStudRuled`: stud or
    anti-stud points, upright; the rule the studio restuds by) that connects to
    nothing (by studs, or by Technic points: `isTechnicJoined`, the studio's
    restud exemption too) and is not where studs put it. A lone Technic brick
    (3700) half a stud off is misaligned; one pinned or on an axle is not. Either it rests on
    the ground with its origin off the stud lattice (`Connectivity.studOffset`),
    or it sits on studs below (a stud of another part at its anti-stud height,
    under its footprint). A part connects when one of its anti-studs lies within
    `coincideTolerance` (0.5 LDU) of a stud of another part, so intentional
    offsets such as a jumper plate's are healthy. A part with nothing under it is
    not reported: Tidy up never drops a floating part.
  - `Overlapping` — two parts whose effective boxes (every box of
    `Connectivity.collisionBoxes`, stud protrusions trimmed: the boxes the
    studio's drags collide with) intersect by more than `overlapTolerance` (1 LDU). Touching
    faces do not count. A Technic axle or pin is not an overlap with the part it
    connects to (`technicJoined`), so an axle through a gear is fine. Meshing
    gears (`gearsMeshing`) are likewise exempt so pitch-circle tooth
    intersections do not flag legitimate gear trains.

Boxes come from the catalog for catalog parts, otherwise from the part's loaded
geometry (`Connectivity.geometryBounds`, as in the studio). A part whose geometry is not loaded yet is left out of the check until
it arrives.

`plan` returns one `Fix` per part to move, in id order, from its document matrix
to its planned one:

1.  Each misaligned part is snapped (`snapTarget`). On the ground it moves to
    the nearest origin on the stud lattice. On studs below it moves to the
    nearest translation that puts the most anti-studs onto studs, so a
    half-stud-off 1 × 1 brick moves half a stud onto the nearest stud. Its
    height and rotation never change.
2.  Each overlap is resolved by moving one part: the unglued one, or the higher
    id (the later added) when both are unglued. In-place connector snap
    (`findSnapFix`) is attempted first before falling back to the nearest free
    stud-lattice spot (`DragPlane.freeSpotPlacement`). Moves repeat until
    nothing overlaps, or a budget runs out.

Everything is pure and deterministic: the same document, cache and issues give
the same plan.

-}

import Data
import Dict exposing (Dict)
import Gear.Detect as Detect
import Gear.Types exposing (GearSpec)
import I18n exposing (Language(..))
import LDraw.Connectivity as Connectivity exposing (ConnectionType(..), OBB, PartConnectivity)
import LDraw.Document as Document exposing (Document, Placement)
import LDraw.Resolve exposing (PartCache, PartStatus(..))
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Set exposing (Set)
import Studio.DragPlane as DragPlane exposing (Box)


{-| A problem `check` found.
-}
type Issue
    = Misaligned { placement : Int }
    | Overlapping { first : Int, second : Int }


{-| Why a part moves: onto the studs (or the ground lattice), or out of another
part it overlaps.
-}
type FixReason
    = SnapToStud
    | LiftOut { other : Int }


{-| One part to move: its placement id, its document matrix and its planned one.
-}
type alias Fix =
    { placement : Int
    , from : Mat4
    , to : Mat4
    , reason : FixReason
    }


{-| A placement with what the check needs: its connectivity, its effective box
(local and world OBB) and its flags.
-}
type alias Item =
    { id : Int
    , matrix : Mat4
    , conn : PartConnectivity
    , box : Box
    , boxes : List Box
    , obb : OBB
    , obbs : List OBB
    , studs : List ( Vec3, Vec3 )
    , antis : List ( Vec3, Vec3 )
    , glued : Bool
    }


{-| A connection point in world space.
-}
type alias WorldPoint =
    { position : Vec3
    , normal : Vec3
    , connType : ConnectionType
    }


{-| How close (LDU) an anti-stud and a stud must be to count as one connection.
-}
coincideTolerance : Float
coincideTolerance =
    0.5


{-| How far (LDU) two boxes must overlap before they count as overlapping.
-}
overlapTolerance : Float
overlapTolerance =
    1.0


{-| How close (LDU) a Technic point must lie to another's axis to be threaded on it.
-}
axisTolerance : Float
axisTolerance =
    1.0


{-| The stud pitch: the lattice a studded part's origin sits on (mod 20).
-}
latticeStep : Float
latticeStep =
    20.0


{-| How far (LDU) past its footprint a support's studs may lie.
-}
footprintMargin : Float
footprintMargin =
    10.0


{-| The issues in a document: misaligned parts and overlapping pairs.
-}
check : PartCache -> Document -> Set Int -> List Issue
check cache doc glued =
    let
        parts =
            items cache doc glued

        misaligned =
            parts
                |> List.filter (\item -> isMisaligned item (othersOf item parts))
                |> List.map (\item -> Misaligned { placement = item.id })

        overlapping =
            overlapPairs parts
                |> List.map (\( a, b ) -> Overlapping { first = a.id, second = b.id })
    in
    misaligned ++ overlapping


{-| The moves that tidy the document for the given issues (see the module doc).
A misaligned part is snapped; overlaps are resolved from the resulting state.
-}
plan : PartCache -> Document -> Set Int -> List Issue -> List Fix
plan cache doc glued issues =
    let
        original =
            items cache doc glued

        snapIds =
            List.filterMap misalignedId issues
                |> Set.fromList

        ( snapped, snapReasons ) =
            snapStage snapIds original

        budget =
            8 * List.length original + 8

        ( final, reasons ) =
            overlapStage budget snapped snapReasons

        finalById =
            Dict.fromList (List.map (\item -> ( item.id, item )) final)
    in
    original
        |> List.filterMap
            (\item ->
                Maybe.map2
                    (\reason moved ->
                        { placement = item.id
                        , from = item.matrix
                        , to = moved.matrix
                        , reason = reason
                        }
                    )
                    (Dict.get item.id reasons)
                    (Dict.get item.id finalById)
            )


{-| A sentence for a fix, such as "Move 1 x 1 brick half a stud" or "Lift
2 x 4 brick out of another brick". `titleOf` gives a part's readable name from
its file name and colour, and `doc` is the document the fix was planned on.
Defaults to English.
-}
describe : (String -> Int -> String) -> Document -> Fix -> String
describe =
    describeIn En


{-| A sentence for a fix in the requested language.
-}
describeIn : Language -> (String -> Int -> String) -> Document -> Fix -> String
describeIn lang titleOf doc fix =
    let
        name =
            case Document.getPlacement fix.placement doc of
                Just placement ->
                    titleOf placement.part placement.color

                Nothing ->
                    case lang of
                        Fi ->
                            "palikka"

                        En ->
                            "part"
    in
    case fix.reason of
        LiftOut _ ->
            I18n.healthLiftOut lang name

        SnapToStud ->
            let
                shift =
                    originShift fix.from fix.to
            in
            if abs (shift - 10) <= 1 then
                I18n.healthMoveHalfStud lang name

            else if shift < 9 then
                I18n.healthMoveFewLdu lang name

            else
                I18n.healthMoveOntoStuds lang name


misalignedId : Issue -> Maybe Int
misalignedId issue =
    case issue of
        Misaligned { placement } ->
            Just placement

        Overlapping _ ->
            Nothing


{-| How the wording names a snap: a stud (10 LDU) on either axis is "half a
stud", since a part's origin is half a stud off the lattice on one axis.
-}
snapAmount : Float -> String
snapAmount shift =
    if abs (shift - 10) <= 1 then
        "half a stud"

    else if shift < 9 then
        "a few LDU"

    else
        "onto the studs"


{-| The larger of the X and Z shifts of a part's origin, in LDU.
-}
originShift : Mat4 -> Mat4 -> Float
originShift from to =
    let
        ( ax, az ) =
            originXZ from

        ( bx, bz ) =
            originXZ to
    in
    max (abs (ax - bx)) (abs (az - bz))



-- ── Items ───────────────────────────────────────────────────────────────────


{-| The placements of the main submodel that have a known box, in id order.
A part whose geometry is not loaded yet is left out.
-}
items : PartCache -> Document -> Set Int -> List Item
items cache doc glued =
    let
        placements =
            Document.mainPlacements doc
                |> List.sortBy .id

        rawBoxes =
            placements
                |> List.map .part
                |> Set.fromList
                |> Set.toList
                |> List.map (\file -> ( file, rawBoxesOf cache file ))
                |> Dict.fromList
    in
    placements
        |> List.filterMap
            (\placement ->
                case Dict.get placement.part rawBoxes of
                    Just rawList ->
                        if List.isEmpty rawList then
                            Nothing

                        else
                            Just (itemOf cache glued placement.id placement.part placement.matrix)

                    Nothing ->
                        Nothing
            )


itemOf : PartCache -> Set Int -> Int -> String -> Mat4 -> Item
itemOf cache glued id part matrix =
    let
        conn =
            Connectivity.extractPartConnectivity part (linesOf cache)

        effectiveBoxes =
            Connectivity.collisionBoxes conn

        envelopeBox =
            DragPlane.unionBox (List.concatMap (\b -> [ b.min, b.max ]) effectiveBoxes)
                |> Maybe.withDefault (List.head effectiveBoxes |> Maybe.withDefault { min = vec3 0 0 0, max = vec3 0 0 0 })
    in
    placeItem matrix
        { id = id
        , matrix = matrix
        , conn = conn
        , box = envelopeBox
        , boxes = effectiveBoxes
        , obb = Connectivity.toOBB envelopeBox matrix
        , obbs = List.map (\b -> Connectivity.toOBB b matrix) effectiveBoxes
        , studs = []
        , antis = []
        , glued = Set.member id glued
        }


{-| The item at a new matrix, with its box and its world stud points recomputed.
-}
placeItem : Mat4 -> Item -> Item
placeItem matrix item =
    let
        placed =
            { item
                | matrix = matrix
                , obb = Connectivity.toOBB item.box matrix
                , obbs = List.map (\b -> Connectivity.toOBB b matrix) item.boxes
            }
    in
    { placed
        | studs = worldPoints isStud placed
        , antis = worldPoints isAntiStud placed
    }


withMatrix : Mat4 -> Item -> Item
withMatrix =
    placeItem


{-| A part's raw boxes: the catalog's for a catalog part, else the bounds of its
loaded geometry (`Connectivity.geometryBounds`, the box
`Connectivity.extractPartConnectivity` gives the studio for it), else none:
the part is left out of the check until its geometry arrives.
-}
rawBoxesOf : PartCache -> String -> List Box
rawBoxesOf cache file =
    case Connectivity.knownCatalogPart file of
        Just catalog ->
            catalog.boundingBoxes

        Nothing ->
            linesOf cache file
                |> Maybe.andThen (Connectivity.geometryBounds (linesOf cache))
                |> Maybe.map List.singleton
                |> Maybe.withDefault []


linesOf : PartCache -> String -> Maybe (List LDrawLine)
linesOf cache name =
    case Dict.get (normaliseName name) cache of
        Just (Loaded lines) ->
            Just lines

        _ ->
            Nothing


normaliseName : String -> String
normaliseName name =
    String.toLower (String.replace "\\" "/" name)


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


isStud : ConnectionType -> Bool
isStud connType =
    case connType of
        Stud ->
            True

        _ ->
            False


isAntiStud : ConnectionType -> Bool
isAntiStud connType =
    case connType of
        AntiStud ->
            True

        _ ->
            False



-- ── Stud rule ───────────────────────────────────────────────────────────────


worldPoints : (ConnectionType -> Bool) -> Item -> List ( Vec3, Vec3 )
worldPoints keep item =
    item.conn.connections
        |> List.filter (\point -> keep point.connType)
        |> List.map
            (\point ->
                let
                    world =
                        Connectivity.transformPoint item.matrix item.id point
                in
                ( world.worldPosition, world.worldNormal )
            )


upwardStudsOf : Item -> List Vec3
upwardStudsOf item =
    item.studs
        |> List.filterMap
            (\( pos, norm ) ->
                if Vec3.getY norm < -0.7 then
                    Just pos

                else
                    Nothing
            )


antiStudsOf : Item -> List Vec3
antiStudsOf item =
    List.map Tuple.first item.antis


{-| The bottom of the box (the largest Y, as LDraw's Y points down) is on the ground.
-}
restsOnGround : Item -> Bool
restsOnGround item =
    abs (Vec3.getY (DragPlane.worldBox item.matrix item.box).max) <= coincideTolerance


{-| Whether the origin's X and Z sit on the stud lattice for the part's rotation.
-}
latticeOk : Item -> Bool
latticeOk item =
    let
        ( x, z ) =
            originXZ item.matrix

        offset =
            Connectivity.studOffset item.conn item.matrix
    in
    abs (DragPlane.snapTo offset.x latticeStep x - x)
        <= coincideTolerance
        && abs (DragPlane.snapTo offset.z latticeStep z - z)
        <= coincideTolerance


{-| Whether one of the part's anti-studs sits on a stud of another part, with
opposing normals (dot antiNormal studNormal < −0.7).
-}
connects : Item -> List Item -> Bool
connects item others =
    let
        otherStuds =
            List.concatMap .studs others
    in
    List.any
        (\( antiPos, antiNorm ) ->
            List.any
                (\( studPos, studNorm ) ->
                    distance antiPos studPos
                        <= coincideTolerance
                        && Vec3.dot antiNorm studNorm
                        < -0.7
                )
                otherStuds
        )
        item.antis


{-| The height the part's anti-studs sit at: the lowest of them (largest Y).
-}
levelOf : Item -> Maybe Float
levelOf item =
    antiStudsOf item
        |> List.map Vec3.getY
        |> List.maximum


{-| The studs of other parts at the part's anti-stud height, under its footprint.
Only upward-facing studs (normal Y < -0.7) can vertically support an upright part.
-}
supportStuds : Item -> List Item -> List Vec3
supportStuds item others =
    case levelOf item of
        Nothing ->
            []

        Just level ->
            let
                footprint =
                    DragPlane.worldBox item.matrix item.box
            in
            List.concatMap upwardStudsOf others
                |> List.filter
                    (\stud ->
                        abs (Vec3.getY stud - level)
                            <= coincideTolerance
                            && inFootprint footprint stud
                    )


inFootprint : Box -> Vec3 -> Bool
inFootprint box point =
    Vec3.getX point
        >= Vec3.getX box.min
        - footprintMargin
        && Vec3.getX point
        <= Vec3.getX box.max
        + footprintMargin
        && Vec3.getZ point
        >= Vec3.getZ box.min
        - footprintMargin
        && Vec3.getZ point
        <= Vec3.getZ box.max
        + footprintMargin


isMisaligned : Item -> List Item -> Bool
isMisaligned item others =
    (Connectivity.isStudRuled item.conn item.matrix
        && not (connects item others)
        && not (List.any (technicJoined item) others)
        && (if restsOnGround item then
                not (latticeOk item)

            else
                not (List.isEmpty (supportStuds item others))
           )
    )
        || (wheelTireSnap item others /= Nothing)


{-| The planned matrix that snaps a misaligned part, or `Nothing` when no
better place is known.
-}
snapTarget : Item -> List Item -> Maybe Mat4
snapTarget item others =
    case wheelTireSnap item others of
        Just mat ->
            Just mat

        Nothing ->
            if restsOnGround item then
                groundSnap item

            else
                supportSnap item others


{-| If a tire is slightly off-center (between 0.5 and 8 LDU) from a compatible
wheel rim with aligned axle normals, snap it concentrically onto the rim.
-}
wheelTireSnap : Item -> List Item -> Maybe Mat4
wheelTireSnap item others =
    let
        tires =
            wheelPoints item
                |> List.filter
                    (\p ->
                        case p.connType of
                            Connectivity.WheelTire _ ->
                                True

                            _ ->
                                False
                    )
    in
    if List.isEmpty tires then
        Nothing

    else
        let
            otherRims =
                List.concatMap wheelPoints others
                    |> List.filter
                        (\p ->
                            case p.connType of
                                Connectivity.WheelRim _ ->
                                    True

                                _ ->
                                    False
                        )

            alreadyMounted =
                List.any
                    (\t ->
                        List.any
                            (\r ->
                                Connectivity.isCompatible t.connType r.connType
                                    && distance t.position r.position
                                    <= coincideTolerance
                            )
                            otherRims
                    )
                    tires
        in
        if alreadyMounted then
            Nothing

        else
            tires
                |> List.concatMap
                    (\t ->
                        otherRims
                            |> List.filterMap
                                (\r ->
                                    let
                                        d =
                                            distance t.position r.position
                                    in
                                    if
                                        Connectivity.isCompatible t.connType r.connType
                                            && (d > coincideTolerance)
                                            && (d <= 8.0)
                                            && (abs (Vec3.dot t.normal r.normal) > 0.9)
                                    then
                                        Just ( d, Vec3.sub r.position t.position )

                                    else
                                        Nothing
                                )
                    )
                |> List.sortBy Tuple.first
                |> List.head
                |> Maybe.map
                    (\( _, delta ) ->
                        Mat4.mul
                            (Mat4.makeTranslate3 (Vec3.getX delta) (Vec3.getY delta) (Vec3.getZ delta))
                            item.matrix
                    )


groundSnap : Item -> Maybe Mat4
groundSnap item =
    let
        ( x, z ) =
            originXZ item.matrix

        offset =
            Connectivity.studOffset item.conn item.matrix

        targetX =
            DragPlane.snapTo offset.x latticeStep x

        targetZ =
            DragPlane.snapTo offset.z latticeStep z
    in
    if abs (targetX - x) <= coincideTolerance && abs (targetZ - z) <= coincideTolerance then
        Nothing

    else
        Just (translated (targetX - x) (targetZ - z) item.matrix)


{-| Moves a part on the studs below. Each candidate translation puts one
anti-stud on one stud; the best one puts the most anti-studs on studs, then is
the nearest to no move, then is the first in order (so ties are deterministic).
-}
supportSnap : Item -> List Item -> Maybe Mat4
supportSnap item others =
    let
        studs =
            supportStuds item others

        antis =
            antiStudsOf item

        candidates =
            List.concatMap
                (\stud ->
                    List.map
                        (\anti -> ( Vec3.getX stud - Vec3.getX anti, Vec3.getZ stud - Vec3.getZ anti ))
                        antis
                )
                studs

        score ( tx, tz ) =
            antis
                |> List.filter
                    (\anti ->
                        List.any
                            (\stud ->
                                abs (Vec3.getX stud - (Vec3.getX anti + tx))
                                    <= coincideTolerance
                                    && abs (Vec3.getZ stud - (Vec3.getZ anti + tz))
                                    <= coincideTolerance
                            )
                            studs
                    )
                |> List.length

        ranked =
            candidates
                |> List.map (\t -> ( score t, t ))
                |> List.sortWith rank
    in
    case ranked of
        ( best, ( tx, tz ) ) :: _ ->
            if best > 0 && (abs tx > coincideTolerance || abs tz > coincideTolerance) then
                Just (translated tx tz item.matrix)

            else
                Nothing

        [] ->
            Nothing


rank : ( Int, ( Float, Float ) ) -> ( Int, ( Float, Float ) ) -> Order
rank ( scoreA, ( ax, az ) ) ( scoreB, ( bx, bz ) ) =
    case compare scoreB scoreA of
        EQ ->
            case compare (ax * ax + az * az) (bx * bx + bz * bz) of
                EQ ->
                    compare ( ax, az ) ( bx, bz )

                other ->
                    other

        other ->
            other


snapStage : Set Int -> List Item -> ( List Item, Dict Int FixReason )
snapStage ids list =
    let
        ( acc, reasons ) =
            List.foldl
                (\item ( done, found ) ->
                    if Set.member item.id ids && not item.glued then
                        case snapTarget item (othersOf item list) of
                            Just matrix ->
                                ( withMatrix matrix item :: done, Dict.insert item.id SnapToStud found )

                            Nothing ->
                                ( item :: done, found )

                    else
                        ( item :: done, found )
                )
                ( [], Dict.empty )
                list
    in
    ( List.reverse acc, reasons )



-- ── Overlaps ────────────────────────────────────────────────────────────────


overlapPairs : List Item -> List ( Item, Item )
overlapPairs list =
    List.concatMap
        (\a ->
            list
                |> List.filter (\b -> a.id < b.id && overlaps a b)
                |> List.map (\b -> ( a, b ))
        )
        list


overlaps : Item -> Item -> Bool
overlaps a b =
    List.any (\obbA -> List.any (\obbB -> Connectivity.testOBB overlapTolerance obbA obbB) b.obbs) a.obbs
        && not (technicJoined a b)
        && not (clipBarJoined a b)
        && not (studJoined a b)
        && not (gearsMeshing a b)
        && not (wheelJoined a b)
        && not (rotationalJoined a b)


{-| Whether a clip or bar hole (hollow stud) of one part connects to a bar of the
other (such as connected chain links 3711.dat, a flag on a mast, or a bar in a
cone's hollow stud).
-}
clipBarJoined : Item -> Item -> Bool
clipBarJoined a b =
    let
        pointsB =
            clipBarPoints b
    in
    List.any
        (\p -> List.any (\q -> joins p q || joins q p) pointsB)
        (clipBarPoints a)


clipBarPoints : Item -> List WorldPoint
clipBarPoints item =
    item.conn.connections
        |> List.filter
            (\point ->
                case point.connType of
                    ClipMale _ ->
                        True

                    BarFemale _ ->
                        True

                    BarHole _ ->
                        True

                    _ ->
                        False
            )
        |> List.map
            (\point ->
                let
                    world =
                        Connectivity.transformPoint item.matrix item.id point
                in
                { position = world.worldPosition
                , normal = world.worldNormal
                , connType = point.connType
                }
            )


{-| Whether two parts are mated halves of a hinge, a turntable or a ball joint
(`Connectivity.rotationalJoint`: compatible points together, parallel axes for
hinges and turntables): their knuckles, discs and balls interleave by design.
-}
rotationalJoined : Item -> Item -> Bool
rotationalJoined a b =
    let
        pointsB =
            rotationalPoints b
    in
    List.any
        (\p -> List.any (\q -> Connectivity.rotationalJoint p q /= Nothing) pointsB)
        (rotationalPoints a)


rotationalPoints : Item -> List Connectivity.WorldConnectionPoint
rotationalPoints item =
    item.conn.connections
        |> List.filter (\point -> Connectivity.isRotational point.connType)
        |> List.map (Connectivity.transformPoint item.matrix item.id)


{-| Whether a wheel rim and matching tire are concentrically mounted.
Exempts tire-on-rim assemblies from collision overlaps.
-}
wheelJoined : Item -> Item -> Bool
wheelJoined a b =
    let
        pointsA =
            wheelPoints a

        pointsB =
            wheelPoints b
    in
    List.any
        (\p ->
            List.any
                (\q ->
                    Connectivity.isCompatible p.connType q.connType
                        && distance p.position q.position
                        <= 2.0
                )
                pointsB
        )
        pointsA


wheelPoints : Item -> List WorldPoint
wheelPoints item =
    item.conn.connections
        |> List.filter
            (\point ->
                case point.connType of
                    Connectivity.WheelRim _ ->
                        True

                    Connectivity.WheelTire _ ->
                        True

                    _ ->
                        False
            )
        |> List.map
            (\point ->
                let
                    world =
                        Connectivity.transformPoint item.matrix item.id point
                in
                { position = world.worldPosition
                , normal = world.worldNormal
                , connType = point.connType
                }
            )


{-| Whether a stud of one part connects with an anti-stud of the other, or vice-versa.
Exempts connected parts whose geometry boxes might slightly overlap studs.
-}
studJoined : Item -> Item -> Bool
studJoined a b =
    connects a [ b ] || connects b [ a ]


{-| Whether a Technic point of one part is threaded on, or coincides with, a
compatible Technic point of the other: an axle through a gear's hole, a pin in a
beam's hole. A hole threaded by an axle's line counts whatever its own direction,
since a beam's holes need not run along the axle.
-}
technicJoined : Item -> Item -> Bool
technicJoined a b =
    isTechnicJoined ( a.conn, a.matrix ) ( b.conn, b.matrix )


{-| `technicJoined` for two parts given by connectivity and world matrix: the
exemption from the stud rule that `Studio.Core`'s restud and the workspace's
lattice re-snap share with Health's Misaligned check.
-}
isTechnicJoined : ( PartConnectivity, Mat4 ) -> ( PartConnectivity, Mat4 ) -> Bool
isTechnicJoined ( connA, matrixA ) ( connB, matrixB ) =
    let
        pointsA =
            technicPoints connA matrixA
    in
    not (List.isEmpty pointsA)
        && (let
                pointsB =
                    technicPoints connB matrixB
            in
            List.any
                (\p -> List.any (\q -> joins p q || joins q p) pointsB)
                pointsA
           )


technicPoints : PartConnectivity -> Mat4 -> List WorldPoint
technicPoints conn matrix =
    conn.connections
        |> List.filter (\point -> isTechnicType point.connType)
        |> List.map
            (\point ->
                let
                    world =
                        Connectivity.transformPoint matrix 0 point
                in
                { position = world.worldPosition
                , normal = world.worldNormal
                , connType = point.connType
                }
            )


joins : WorldPoint -> WorldPoint -> Bool
joins male female =
    Connectivity.isCompatible male.connType female.connType
        && (distance male.position female.position
                <= coincideTolerance
                || distanceToAxis female.position male.position male.normal
                <= axisTolerance
           )


distanceToAxis : Vec3 -> Vec3 -> Vec3 -> Float
distanceToAxis point origin direction =
    let
        offset =
            Vec3.sub point origin

        along =
            Vec3.dot offset direction
    in
    Vec3.length (Vec3.sub offset (Vec3.scale along direction))


{-| Whether two gears legitimately mesh.
Pitch-circle intersections are valid kinematic connections, not collisions.
-}
gearsMeshing : Item -> Item -> Bool
gearsMeshing a b =
    case ( gearSpecOf a.conn.part, gearSpecOf b.conn.part ) of
        ( Just specA, Just specB ) ->
            let
                instA =
                    { id = a.id
                    , spec = specA
                    , color = 16
                    , worldPosition = Mat4.transform a.matrix (vec3 0 0 0)
                    , worldMatrix = a.matrix
                    }

                instB =
                    { id = b.id
                    , spec = specB
                    , color = 16
                    , worldPosition = Mat4.transform b.matrix (vec3 0 0 0)
                    , worldMatrix = b.matrix
                    }
            in
            Detect.meshing instA instB

        _ ->
            False


gearSpecOf : String -> Maybe GearSpec
gearSpecOf partName =
    let
        clean =
            normalisePartName partName
    in
    Data.gearParts
        |> List.filter (\s -> normalisePartName s.partFile == clean)
        |> List.head


normalisePartName : String -> String
normalisePartName name =
    let
        lower =
            String.toLower (String.replace "\\" "/" name)

        baseName =
            case List.reverse (String.split "/" lower) of
                first :: _ ->
                    first

                [] ->
                    lower
    in
    if String.endsWith ".dat" baseName then
        String.dropRight 4 baseName

    else
        baseName


{-| The mover of an overlapping pair, and the part it is moved away from.
-}
moverFor : ( Item, Item ) -> Maybe ( Item, Item )
moverFor ( a, b ) =
    case ( a.glued, b.glued ) of
        ( True, True ) ->
            Nothing

        ( False, True ) ->
            Just ( a, b )

        _ ->
            Just ( b, a )


technicCompatible : Item -> Item -> Bool
technicCompatible a b =
    List.any
        (\p ->
            isTechnicType p.connType
                && List.any (\q -> isTechnicType q.connType && Connectivity.isCompatible p.connType q.connType) b.conn.connections
        )
        a.conn.connections


findSnapFix : Item -> Item -> List Item -> Maybe Mat4
findSnapFix mover other list =
    let
        others =
            othersOf mover list

        technicMates =
            if technicCompatible mover other then
                [ other ]

            else
                []

        candidatePartners =
            technicMates
                ++ List.filter
                    (\p ->
                        not (List.member p.id (List.map .id technicMates))
                            && (technicJoined mover p || studJoined mover p)
                    )
                    others

        targetPoints =
            List.concatMap
                (\item ->
                    List.map (Connectivity.transformPoint item.matrix item.id) item.conn.connections
                )
                candidatePartners

        candidates =
            Connectivity.solveSnapCandidates 24.0 0 mover.matrix mover.conn.connections targetPoints

        isValid candidate =
            let
                snappedMover =
                    withMatrix candidate.snapMatrix mover
            in
            not (List.any (overlaps snappedMover) others)
    in
    candidates
        |> List.filter isValid
        |> List.map .snapMatrix
        |> List.head


overlapStage : Int -> List Item -> Dict Int FixReason -> ( List Item, Dict Int FixReason )
overlapStage budget list reasons =
    if budget <= 0 then
        ( list, reasons )

    else
        case List.filterMap moverFor (overlapPairs list) of
            ( mover, other ) :: _ ->
                case findSnapFix mover other list of
                    Just snappedMatrix ->
                        let
                            moved =
                                withMatrix snappedMatrix mover

                            next =
                                List.map
                                    (\item ->
                                        if item.id == mover.id then
                                            moved

                                        else
                                            item
                                    )
                                    list
                        in
                        overlapStage (budget - 1) next (Dict.insert mover.id SnapToStud reasons)

                    Nothing ->
                        let
                            spot =
                                DragPlane.freeSpotPlacement
                                    { box = mover.box
                                    , matrix = mover.matrix
                                    , offset = Connectivity.studOffset mover.conn mover.matrix
                                    , start = originXZ mover.matrix
                                    , gridStep = latticeStep
                                    , others = List.map (\item -> DragPlane.worldBox item.matrix item.box) (othersOf mover list)
                                    }

                            moved =
                                withMatrix spot mover

                            next =
                                List.map
                                    (\item ->
                                        if item.id == mover.id then
                                            moved

                                        else
                                            item
                                    )
                                    list
                        in
                        overlapStage (budget - 1) next (Dict.insert mover.id (LiftOut { other = other.id }) reasons)

            [] ->
                ( list, reasons )



-- ── Geometry helpers ────────────────────────────────────────────────────────


othersOf : Item -> List Item -> List Item
othersOf item list =
    List.filter (\other -> other.id /= item.id) list


translated : Float -> Float -> Mat4 -> Mat4
translated dx dz matrix =
    Mat4.mul (Mat4.makeTranslate3 dx 0 dz) matrix


{-| The translation that puts the first stud-ruled part of `ids` back on the
stud lattice in `doc`, expressed in the active submodel's frame (`accum` maps
that frame to world space; pass `Nothing` when already working in the main
submodel).

Stud-lattice alignment and `Connectivity.isStudRuled` are evaluated in world
space; the Technic-joint exemption (`isTechnicJoined`) is evaluated in the
submodel's own frame, where both `ids` and `placements` sit. Returns `Nothing`
when no part of `ids` is stud-ruled, the selection is already aligned (within
1e-4 LDU), `accum` is not invertible, or a part of `ids` is Technic-joined to
a placement in `placements` outside `ids`.

Callers decide whether fine mode or grid-step settings suppress the re-snap.

-}
restudDelta :
    (String -> Maybe (List LDrawLine))
    -> Maybe Mat4
    -> List Placement
    -> Document
    -> List Int
    -> Maybe Vec3
restudDelta resolveLines maybeAccum placements doc ids =
    let
        selectedPlacements =
            List.filterMap (\id -> Document.getPlacement id doc) ids

        selectedConns =
            Connectivity.connectivityTable resolveLines (List.map .part selectedPlacements)

        selected =
            List.map
                (\p -> ( p, Connectivity.connectivityIn selectedConns resolveLines p.part ))
                selectedPlacements
    in
    if isTechnicHeld resolveLines placements ids selected then
        Nothing

    else
        restudFirstInFrame maybeAccum selected


{-| Whether one of the `selected` placements (with their connectivity) is
Technic-joined in the submodel's frame to a placement in `placements` outside
`ids`.
-}
isTechnicHeld :
    (String -> Maybe (List LDrawLine))
    -> List Placement
    -> List Int
    -> List ( Placement, PartConnectivity )
    -> Bool
isTechnicHeld resolveLines placements ids selected =
    let
        withTechnic =
            List.filter (\( _, conn ) -> List.any (.connType >> isTechnicType) conn.connections) selected
    in
    if List.isEmpty withTechnic then
        False

    else
        let
            idSet =
                Set.fromList ids

            others =
                List.filter (\p -> not (Set.member p.id idSet)) placements

            conns =
                Connectivity.connectivityTable resolveLines (List.map .part others)

            otherConns =
                List.map (\o -> ( Connectivity.connectivityIn conns resolveLines o.part, o.matrix )) others
        in
        List.any
            (\( p, conn ) -> List.any (isTechnicJoined ( conn, p.matrix )) otherConns)
            withTechnic


restudFirstInFrame : Maybe Mat4 -> List ( Placement, PartConnectivity ) -> Maybe Vec3
restudFirstInFrame maybeAccum selected =
    let
        toWorldMatrix matrix =
            case maybeAccum of
                Just accum ->
                    Mat4.mul accum matrix

                Nothing ->
                    matrix

        studded =
            selected
                |> List.filterMap
                    (\( p, conn ) ->
                        let
                            worldMatrix =
                                toWorldMatrix p.matrix
                        in
                        if Connectivity.isStudRuled conn worldMatrix then
                            Just ( conn, worldMatrix )

                        else
                            Nothing
                    )
                |> List.head
    in
    case studded of
        Just ( conn, worldMatrix ) ->
            let
                origin =
                    Mat4.transform worldMatrix (vec3 0 0 0)

                offset =
                    Connectivity.studOffset conn worldMatrix

                dx =
                    DragPlane.snapTo offset.x latticeStep (Vec3.getX origin) - Vec3.getX origin

                dz =
                    DragPlane.snapTo offset.z latticeStep (Vec3.getZ origin) - Vec3.getZ origin
            in
            if abs dx < 1.0e-4 && abs dz < 1.0e-4 then
                Nothing

            else
                case maybeAccum of
                    Nothing ->
                        Just (vec3 dx 0 dz)

                    Just accum ->
                        case Mat4.inverse accum of
                            Just inv ->
                                Just
                                    (Vec3.sub
                                        (Mat4.transform inv (Vec3.add origin (vec3 dx 0 dz)))
                                        (Mat4.transform inv origin)
                                    )

                            Nothing ->
                                Nothing

        Nothing ->
            Nothing


originXZ : Mat4 -> ( Float, Float )
originXZ matrix =
    let
        origin =
            Mat4.transform matrix (vec3 0 0 0)
    in
    ( Vec3.getX origin, Vec3.getZ origin )


distance : Vec3 -> Vec3 -> Float
distance a b =
    Vec3.length (Vec3.sub a b)
