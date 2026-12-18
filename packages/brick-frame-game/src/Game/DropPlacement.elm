module Game.DropPlacement exposing
    ( Lookup, catalogLookup, cacheLookup
    , WorldPart, worldParts
    , LocalInfo, localInfo
    , Options, Lot, defaultOptions
    , dropMatrix, place
    , studSpot, restOn, hangOn, isBar
    , worldPoints, worldBox, worldBoxes
    , unionBoxes, boxCentre, shiftBox, overlaps, overlapsAcross
    , snap20, studHeight
    )

{-| Where a part added from a game's palette goes: on free studs of the build,
as close as possible to the selected parts (or the middle of the build), with
as many of its anti-studs on studs as it can, and without running into any
part. A part with no anti-studs rests on top of the selection (or the build);
with `hangClips`, a part that holds a bar (a clip or a hollow-stud bar hole)
hangs on a selected (or the first) mast. The part keeps its orientation, except
that one which fits on no free studs as it is but does a quarter turn about
the vertical goes on them turned (a 2 x 4 brick across a deck only two studs
wide between big tyres); the player turns it after. A turntable top goes onto
a free turntable base of its size.

This is the drop placement brick-racer, brick-sails and brick-city each kept a
copy of (`localInfo` / `worldPoints` / `worldBox` / `studSpot` / `restOn`, plus
sails' clips and city's lot), shared and built on a connectivity `Lookup`:

  - `cacheLookup` reads parts like `Studio.Core` does
    (`Connectivity.extractPartConnectivity` with the loaded part cache): the
    connection table first, else the connection primitives and geometry
    bounds of the loaded part, so an untabled part gets its real studs and box;
  - `catalogLookup` is the table alone (an untabled part is a 1 × 1 brick with
    no points), the old behaviour.

Every box of a part counts for collisions (`worldBoxes`, as the studio's
drags); the union of its boxes is its footprint for resting.


# Connectivity

@docs Lookup, catalogLookup, cacheLookup


# Parts in world space

@docs WorldPart, worldParts


# What a new part brings

@docs LocalInfo, localInfo


# Placing

@docs Options, Lot, defaultOptions
@docs dropMatrix, place
@docs studSpot, restOn, hangOn, isBar


# Helpers

@docs worldPoints, worldBox, worldBoxes
@docs unionBoxes, boxCentre, shiftBox, overlaps, overlapsAcross
@docs snap20, studHeight

-}

import Dict
import LDraw.Connectivity as Connectivity exposing (BoundingBox3D, ConnectionType(..), PartConnectivity)
import LDraw.Document as Document exposing (Document, Placement)
import LDraw.Resolve exposing (PartCache, PartStatus(..))
import LDraw.Types exposing (LDrawLine)
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Set exposing (Set)



-- ── Connectivity ─────────────────────────────────────────────────────────────


{-| A part's connectivity by file name.
-}
type alias Lookup =
    String -> PartConnectivity


{-| The connection table alone (`Connectivity.knownCatalogPart`, moved names
followed); a part without an entry has no points and `Connectivity.defaultBox`.
-}
catalogLookup : Lookup
catalogLookup file =
    Connectivity.knownCatalogPart file
        |> Maybe.withDefault { part = file, connections = [], boundingBoxes = [ Connectivity.defaultBox ] }


{-| The studio's lookup: `Connectivity.extractPartConnectivity` over the loaded
part cache (names normalised as the cache keys them), so a part without a
table entry gets the studs, anti-studs and holes of its connection primitives
and its geometry's bounds once it has loaded.
-}
cacheLookup : PartCache -> Lookup
cacheLookup cache file =
    Connectivity.extractPartConnectivity file (resolveIn cache)


resolveIn : PartCache -> String -> Maybe (List LDrawLine)
resolveIn cache name =
    let
        normalised =
            String.toLower (String.replace "\\" "/" (String.trim name))
    in
    case Dict.get normalised cache of
        Just (Loaded lines) ->
            Just lines

        _ ->
            case Dict.get name cache of
                Just (Loaded lines) ->
                    Just lines

                _ ->
                    Nothing



-- ── Parts in world space ─────────────────────────────────────────────────────


{-| A leaf part in world space: its file and its world matrix.
-}
type alias WorldPart =
    { part : String
    , matrix : Mat4
    }


{-| Every leaf part of a placement in world space (a submodel reference is
expanded, nested ones too, up to 8 levels).
-}
worldParts : Document -> Placement -> List WorldPart
worldParts doc placement =
    worldPartsHelp doc 0 Mat4.identity placement


worldPartsHelp : Document -> Int -> Mat4 -> Placement -> List WorldPart
worldPartsHelp doc depth parent placement =
    let
        matrix =
            Mat4.mul parent placement.matrix
    in
    if depth < 8 && Document.isSubmodelReference placement doc then
        Document.placementsOf placement.part doc
            |> List.concatMap (worldPartsHelp doc (depth + 1) matrix)

    else
        [ { part = placement.part, matrix = matrix } ]



-- ── What a new part brings ───────────────────────────────────────────────────


{-| What placing knows of a part, in part space: its down-facing anti-studs,
whether it holds a bar (a `ClipMale` or a `BarHole`), the union of its boxes
and each box.
-}
type alias LocalInfo =
    { antiStuds : List Vec3
    , clips : Bool
    , box : BoundingBox3D
    , boxes : List BoundingBox3D
    }


{-| A part's `LocalInfo` through `lookup`.
-}
localInfo : Lookup -> String -> LocalInfo
localInfo lookup partFile =
    let
        conn =
            lookup partFile

        boxes =
            if List.isEmpty conn.boundingBoxes then
                [ Connectivity.defaultBox ]

            else
                conn.boundingBoxes
    in
    { antiStuds =
        conn.connections
            |> List.filter (\c -> c.connType == AntiStud && Vec3.getY c.normal > 0.7)
            |> List.map .localPosition
    , clips = List.any (\c -> holdsBar c.connType) conn.connections
    , box = unionBoxes (List.map Just boxes) |> Maybe.withDefault Connectivity.defaultBox
    , boxes = boxes
    }


holdsBar : ConnectionType -> Bool
holdsBar connType =
    case connType of
        ClipMale _ ->
            True

        BarHole _ ->
            True

        _ ->
            False



-- ── Placing ──────────────────────────────────────────────────────────────────


{-| How a game places:

  - `hangClips`: a part that holds a bar hangs on a mast (`isBar`) at its top
    when that is clear (brick-sails' flags and sails);
  - `liftUntilClear`: a resting part is lifted in 24 LDU steps (up to 16) until
    it runs into nothing (brick-sails);
  - `lot`: the build area (brick-city's 8 × 8 lot): resting spots are clamped
    into it and stud spots outside it are refused;
  - `emptyTarget`: where to aim when nothing is selected (default: the middle
    of the build; brick-city aims at the lot's centre).

-}
type alias Options =
    { hangClips : Bool
    , liftUntilClear : Bool
    , lot : Maybe Lot
    , emptyTarget : Maybe Vec3
    }


{-| A square build area centred on the origin: `halfWidth` LDU each way on X and
Z, parts no higher than `maxHeight` LDU above the ground (Y = 0, -Y up), none
reaching below `floorY`.
-}
type alias Lot =
    { halfWidth : Float
    , maxHeight : Float
    , floorY : Float
    }


{-| No clips, no lifting, no lot, aim at the middle of the build.
-}
defaultOptions : Options
defaultOptions =
    { hangClips = False, liftUntilClear = False, lot = Nothing, emptyTarget = Nothing }


{-| The matrix for a new `partFile` in a document: `place` with every main
placement's leaf parts, and the selected ones that are not submodel references
(a whole base or hull is not "selected" for aiming).
-}
dropMatrix : Options -> Lookup -> Document -> Set Int -> String -> Mat4
dropMatrix options lookup doc selection partFile =
    place options
        lookup
        { everything = Document.mainPlacements doc |> List.concatMap (worldParts doc)
        , selected =
            Document.mainPlacements doc
                |> List.filter (\p -> Set.member p.id selection && not (Document.isSubmodelReference p doc))
                |> List.concatMap (worldParts doc)
        }
        partFile


{-| The matrix for a new `partFile` given the build's leaf parts and the
selected ones (see the module doc).
-}
place : Options -> Lookup -> { everything : List WorldPart, selected : List WorldPart } -> String -> Mat4
place options lookup { everything, selected } partFile =
    let
        aimAt =
            if List.isEmpty selected then
                everything

            else
                selected

        targetBox =
            unionBoxes (List.map (worldBox lookup) aimAt)

        target =
            case ( selected, options.emptyTarget ) of
                ( [], Just t ) ->
                    t

                _ ->
                    boxCentre targetBox

        newPart =
            localInfo lookup partFile

        barBox =
            if isBar targetBox then
                targetBox

            else
                everything
                    |> List.filterMap (worldBox lookup)
                    |> List.filter (\b -> isBar (Just b))
                    |> List.head

        hung =
            if options.hangClips && newPart.clips && barBox /= Nothing then
                let
                    m =
                        hangOn barBox newPart
                in
                if clearAt lookup everything newPart (Mat4.transform m (vec3 0 0 0)) then
                    Just m

                else
                    Nothing

            else
                Nothing
    in
    case ( hung, onTurntableBase lookup { everything = everything, selected = selected } partFile target ) of
        ( Just m, _ ) ->
            m

        ( Nothing, Just m ) ->
            m

        ( Nothing, Nothing ) ->
            if List.isEmpty newPart.antiStuds then
                restOn options lookup aimAt newPart target

            else
                case studSpot options lookup everything newPart target of
                    Just translation ->
                        Mat4.makeTranslate translation

                    Nothing ->
                        case studSpot options lookup everything (turnInfo newPart) target of
                            Just translation ->
                                Mat4.mul (Mat4.makeTranslate translation) quarterTurn

                            Nothing ->
                                restOn options lookup everything newPart target


{-| Where a turntable top (a part with a `TurntableTop` point) goes: onto a free
turntable base of its size (an upward `TurntableBase` point no top sits on),
a selected one first, else the one nearest the target. The two points meet,
so the halves are mated; with no free base, `Nothing`.
-}
onTurntableBase : Lookup -> { everything : List WorldPart, selected : List WorldPart } -> String -> Vec3 -> Maybe Mat4
onTurntableBase lookup { everything, selected } partFile target =
    let
        topPoint =
            (lookup partFile).connections
                |> List.filterMap
                    (\c ->
                        case c.connType of
                            TurntableTop size ->
                                Just ( size, c.localPosition )

                            _ ->
                                Nothing
                    )
                |> List.head

        turntablePoints pick parts =
            parts
                |> List.concatMap
                    (\wp ->
                        (lookup wp.part).connections
                            |> List.filterMap
                                (\c ->
                                    pick c.connType
                                        |> Maybe.map
                                            (\size ->
                                                let
                                                    position =
                                                        Mat4.transform wp.matrix c.localPosition
                                                in
                                                { size = size
                                                , position = position
                                                , normal = Vec3.sub (Mat4.transform wp.matrix (Vec3.add c.localPosition c.normal)) position
                                                }
                                            )
                                )
                    )

        bases =
            turntablePoints
                (\t ->
                    case t of
                        TurntableBase size ->
                            Just size

                        _ ->
                            Nothing
                )

        taken =
            turntablePoints
                (\t ->
                    case t of
                        TurntableTop size ->
                            Just size

                        _ ->
                            Nothing
                )
                everything
                |> List.map (.position >> key)
                |> Set.fromList

        freeBases size parts =
            bases parts
                |> List.filter (\b -> b.size == size && Vec3.getY b.normal < -0.7 && not (Set.member (key b.position) taken))
                |> List.sortBy (\b -> horizontalDistance b.position target)
    in
    topPoint
        |> Maybe.andThen
            (\( size, local ) ->
                (case freeBases size selected of
                    [] ->
                        freeBases size everything

                    some ->
                        some
                )
                    |> List.head
                    |> Maybe.map (\b -> Mat4.makeTranslate (Vec3.sub b.position local))
            )


{-| A quarter turn about the vertical (Y) axis, exactly: (x, y, z) goes to
(z, y, -x), LDraw's `0 0 1 0 1 0 -1 0 0`.
-}
quarterTurn : Mat4
quarterTurn =
    Mat4.fromRecord
        { m11 = 0
        , m12 = 0
        , m13 = 1
        , m14 = 0
        , m21 = 0
        , m22 = 1
        , m23 = 0
        , m24 = 0
        , m31 = -1
        , m32 = 0
        , m33 = 0
        , m34 = 0
        , m41 = 0
        , m42 = 0
        , m43 = 0
        , m44 = 1
        }


{-| A part's `LocalInfo` after `quarterTurn`.
-}
turnInfo : LocalInfo -> LocalInfo
turnInfo info =
    let
        turnPoint v =
            vec3 (Vec3.getZ v) (Vec3.getY v) -(Vec3.getX v)

        turnBox b =
            { min = vec3 (Vec3.getZ b.min) (Vec3.getY b.min) -(Vec3.getX b.max)
            , max = vec3 (Vec3.getZ b.max) (Vec3.getY b.max) -(Vec3.getX b.min)
            }
    in
    { info
        | antiStuds = List.map turnPoint info.antiStuds
        , box = turnBox info.box
        , boxes = List.map turnBox info.boxes
    }


{-| Whether a box is a thin upright bar (a mast): at most one stud across and
taller than 30 LDU.
-}
isBar : Maybe BoundingBox3D -> Bool
isBar box =
    case box of
        Just b ->
            (Vec3.getX b.max - Vec3.getX b.min <= 20)
                && (Vec3.getZ b.max - Vec3.getZ b.min <= 20)
                && (Vec3.getY b.max - Vec3.getY b.min > 30)

        Nothing ->
            False


{-| A part hung on a bar's axis with its top at the bar's top.
-}
hangOn : Maybe BoundingBox3D -> LocalInfo -> Mat4
hangOn box info =
    case box of
        Just b ->
            let
                centre =
                    boxCentre box
            in
            Mat4.makeTranslate3 (Vec3.getX centre) (Vec3.getY b.min + studHeight - Vec3.getY info.box.min) (Vec3.getZ centre)

        Nothing ->
            Mat4.identity


{-| The part above `target` on the stud grid, resting on the highest of the
`below` parts under it (LDraw, -Y up); kept in the lot and lifted clear when
the options say so.
-}
restOn : Options -> Lookup -> List WorldPart -> LocalInfo -> Vec3 -> Mat4
restOn options lookup below info target =
    let
        inLot getMin getMax v =
            case options.lot of
                Just lot ->
                    clamp (-lot.halfWidth - getMin info.box.min) (lot.halfWidth - getMax info.box.max) v |> snap20

                Nothing ->
                    v

        x =
            inLot Vec3.getX Vec3.getX (snap20 (Vec3.getX target))

        z =
            inLot Vec3.getZ Vec3.getZ (snap20 (Vec3.getZ target))

        footprint =
            shiftBox (vec3 x 0 z) info.box

        belowBoxes =
            List.filterMap (worldBox lookup) below

        under =
            List.filter (\b -> overlapsAcross footprint b) belowBoxes

        topY =
            (if List.isEmpty under then
                belowBoxes

             else
                under
            )
                |> List.map (.min >> Vec3.getY)
                |> List.minimum
                |> Maybe.withDefault 0

        initialY =
            topY + studHeight - Vec3.getY info.box.max

        liftUntilClear remaining y =
            let
                colliding =
                    List.filter (overlaps (shiftBox (vec3 x y z) info.box)) belowBoxes
            in
            if remaining <= 0 || List.isEmpty colliding then
                y

            else
                let
                    highestBlockerY =
                        colliding
                            |> List.map (.min >> Vec3.getY)
                            |> List.minimum
                            |> Maybe.withDefault y
                in
                liftUntilClear (remaining - 1) (min (y - 24) (highestBlockerY - Vec3.getY info.box.max))

        clearY =
            if options.liftUntilClear then
                liftUntilClear 16 initialY

            else
                initialY

        finalY =
            case options.lot of
                Just lot ->
                    max (-lot.maxHeight - Vec3.getY info.box.min) clearY

                Nothing ->
                    clearY
    in
    Mat4.makeTranslate3 x finalY z


{-| The best free spot for a part with anti-studs: try putting each of its
anti-studs on each free upward stud of the build, drop the spots where any of
its boxes runs into any box of a part (or that leave the lot), and keep the one
with the most anti-studs on free studs, then the one nearest the target, then
the highest.
-}
studSpot : Options -> Lookup -> List WorldPart -> LocalInfo -> Vec3 -> Maybe Vec3
studSpot options lookup everything info target =
    let
        covered =
            everything
                |> List.concatMap (worldPoints lookup AntiStud)
                |> List.map (.position >> key)
                |> Set.fromList

        free =
            everything
                |> List.concatMap (worldPoints lookup Stud)
                |> List.filter (\s -> Vec3.getY s.normal < -0.7 && not (Set.member (key s.position) covered))

        freeKeys =
            free |> List.map (.position >> key) |> Set.fromList

        candidates =
            free
                |> List.concatMap (\s -> List.map (\a -> Vec3.sub s.position a) info.antiStuds)
                |> List.map (\t -> ( key t, t ))
                |> Dict.fromList
                |> Dict.values

        matched translation =
            List.length (List.filter (\a -> Set.member (key (Vec3.add a translation)) freeKeys) info.antiStuds)

        allBoxes =
            List.concatMap (worldBoxes lookup) everything

        clear translation =
            withinLot options info translation
                && not (List.any (\local -> List.any (overlaps (shiftBox translation local)) allBoxes) info.boxes)
    in
    candidates
        |> List.filter clear
        |> List.map (\t -> ( ( -(matched t), round (horizontalDistance t target), Vec3.getY t ), t ))
        |> List.sortBy Tuple.first
        |> List.head
        |> Maybe.map Tuple.second


clearAt : Lookup -> List WorldPart -> LocalInfo -> Vec3 -> Bool
clearAt lookup everything info translation =
    let
        allBoxes =
            List.concatMap (worldBoxes lookup) everything
    in
    not (List.any (\local -> List.any (overlaps (shiftBox translation local)) allBoxes) info.boxes)


withinLot : Options -> LocalInfo -> Vec3 -> Bool
withinLot options info translation =
    case options.lot of
        Just lot ->
            let
                b =
                    shiftBox translation info.box
            in
            (Vec3.getX b.min >= -lot.halfWidth - 0.5)
                && (Vec3.getX b.max <= lot.halfWidth + 0.5)
                && (Vec3.getZ b.min >= -lot.halfWidth - 0.5)
                && (Vec3.getZ b.max <= lot.halfWidth + 0.5)
                && (Vec3.getY b.min >= -lot.maxHeight - 4.5)
                && (Vec3.getY b.max <= lot.floorY + 0.5)

        Nothing ->
            True


horizontalDistance : Vec3 -> Vec3 -> Float
horizontalDistance a b =
    sqrt ((Vec3.getX a - Vec3.getX b) ^ 2 + (Vec3.getZ a - Vec3.getZ b) ^ 2)


key : Vec3 -> ( Int, Int, Int )
key v =
    ( round (Vec3.getX v), round (Vec3.getY v), round (Vec3.getZ v) )



-- ── Helpers ──────────────────────────────────────────────────────────────────


{-| A part's connection points of one type in world space (position, and the
normal as a world direction).
-}
worldPoints : Lookup -> ConnectionType -> WorldPart -> List { position : Vec3, normal : Vec3 }
worldPoints lookup kind wp =
    (lookup wp.part).connections
        |> List.filter (\c -> c.connType == kind)
        |> List.map
            (\c ->
                let
                    position =
                        Mat4.transform wp.matrix c.localPosition
                in
                { position = position
                , normal = Vec3.sub (Mat4.transform wp.matrix (Vec3.add c.localPosition c.normal)) position
                }
            )


{-| The world-space bounds of all of a part's boxes (axis-aligned).
-}
worldBox : Lookup -> WorldPart -> Maybe BoundingBox3D
worldBox lookup wp =
    unionBoxes (List.map Just (worldBoxes lookup wp))


{-| Each of a part's boxes in world space (axis-aligned around the turned box).
-}
worldBoxes : Lookup -> WorldPart -> List BoundingBox3D
worldBoxes lookup wp =
    (localInfo lookup wp.part).boxes
        |> List.filterMap (\box -> boundsOf (List.map (Mat4.transform wp.matrix) (corners box)))


corners : BoundingBox3D -> List Vec3
corners box =
    List.concatMap
        (\x ->
            List.concatMap
                (\y -> List.map (\z -> vec3 x y z) [ Vec3.getZ box.min, Vec3.getZ box.max ])
                [ Vec3.getY box.min, Vec3.getY box.max ]
        )
        [ Vec3.getX box.min, Vec3.getX box.max ]


boundsOf : List Vec3 -> Maybe BoundingBox3D
boundsOf points =
    case points of
        [] ->
            Nothing

        first :: rest ->
            Just
                (List.foldl
                    (\p acc ->
                        { min = vec3 (min (Vec3.getX p) (Vec3.getX acc.min)) (min (Vec3.getY p) (Vec3.getY acc.min)) (min (Vec3.getZ p) (Vec3.getZ acc.min))
                        , max = vec3 (max (Vec3.getX p) (Vec3.getX acc.max)) (max (Vec3.getY p) (Vec3.getY acc.max)) (max (Vec3.getZ p) (Vec3.getZ acc.max))
                        }
                    )
                    { min = first, max = first }
                    rest
                )


{-| The bounds of the boxes there are.
-}
unionBoxes : List (Maybe BoundingBox3D) -> Maybe BoundingBox3D
unionBoxes boxes =
    boxes
        |> List.filterMap identity
        |> List.concatMap (\b -> [ b.min, b.max ])
        |> boundsOf


{-| The middle of a box, or the origin.
-}
boxCentre : Maybe BoundingBox3D -> Vec3
boxCentre box =
    case box of
        Just b ->
            Vec3.scale 0.5 (Vec3.add b.min b.max)

        Nothing ->
            vec3 0 0 0


{-| A box moved by `t`.
-}
shiftBox : Vec3 -> BoundingBox3D -> BoundingBox3D
shiftBox t b =
    { min = Vec3.add b.min t, max = Vec3.add b.max t }


{-| Whether two boxes overlap seen from above (in X and Z), by more than 2 LDU.
-}
overlapsAcross : BoundingBox3D -> BoundingBox3D -> Bool
overlapsAcross a b =
    let
        apart getter =
            getter a.max - 2 <= getter b.min || getter b.max - 2 <= getter a.min
    in
    not (apart Vec3.getX || apart Vec3.getZ)


{-| Whether two boxes overlap by more than the studs and a little slack: a
part sitting on the studs of another touches it but does not overlap it.
-}
overlaps : BoundingBox3D -> BoundingBox3D -> Bool
overlaps a b =
    let
        apart getter slack =
            getter a.max - slack <= getter b.min || getter b.max - slack <= getter a.min
    in
    not (apart Vec3.getX 2 || apart Vec3.getY (studHeight + 1) || apart Vec3.getZ 2)


{-| The nearest multiple of 20 LDU (one stud).
-}
snap20 : Float -> Float
snap20 v =
    toFloat (round (v / 20)) * 20


{-| How far a stud stands above its part (LDU).
-}
studHeight : Float
studHeight =
    4
