module Gear.Components exposing
    ( ComponentInstance
    , ComponentKind(..)
    , ComponentSpec
    , defaultSpecs
    , extractComponents
    )

{-| Detect non-gear drivetrain components (axles, beams) in a loaded
LDraw part tree.
-}

import Data
import Dict
import LDraw.Connectivity as Connectivity exposing (ConnectionType(..), PartConnectivity)
import LDraw.Resolve exposing (PartCache, PartStatus(..))
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3)
import Set exposing (Set)


{-| What a drivetrain component does: an axle-like shaft (axles and pins, which
turn what they pass through) or a beam (pin holes only, which pins turn in).
-}
type ComponentKind
    = AxleLike
    | Beam


{-| A part file (`"3706.dat"`) and its kind.
-}
type alias ComponentSpec =
    { partFile : String
    , kind : ComponentKind
    }


{-| One component found in a model: its world origin, its shaft axis in world
space (the first axle or pin male point's normal, else the part's local X: LDraw
axles and pins lie along X) and its world matrix.
-}
type alias ComponentInstance =
    { kind : ComponentKind
    , partFile : String
    , color : Int
    , worldPosition : Vec3
    , worldAxis : Vec3
    , worldMatrix : Mat4
    }


{-| The components, derived from the connection table
(`Connectivity.knownCatalogEntry`, so moved names resolve through
`Connectivity.canonicalPart` in `extractComponents`):

  - `AxleLike`: a part with an axle or pin male point and no anti-studs (axles,
    pins, axle-pins; studded bricks and plates with a pin are not shafts);
  - `Beam`: a part with pin holes, no male Technic points, that is not a gear,
    turntable or wheel (liftarms, Technic beams and bricks, beam 1 18654).

-}
defaultSpecs : List ComponentSpec
defaultSpecs =
    let
        gearFiles =
            Set.fromList (List.map .partFile Data.gearParts)
    in
    Connectivity.knownCatalogKeys
        |> List.filterMap
            (\key ->
                Connectivity.knownCatalogEntry key
                    |> Maybe.andThen (kindOf gearFiles (key ++ ".dat"))
                    |> Maybe.map (\kind -> { partFile = key ++ ".dat", kind = kind })
            )


kindOf : Set String -> String -> PartConnectivity -> Maybe ComponentKind
kindOf gearFiles file conn =
    let
        has predicate =
            List.any (\point -> predicate point.connType) conn.connections
    in
    if has isMaleShaft && not (has ((==) AntiStud)) then
        Just AxleLike

    else if
        has isPinHole
            && not (has isMaleShaft)
            && not (Set.member file gearFiles)
            && not (has isWheel)
    then
        Just Beam

    else
        Nothing


isMaleShaft : ConnectionType -> Bool
isMaleShaft connType =
    case connType of
        TechnicAxleMale _ ->
            True

        TechnicPinMale _ ->
            True

        _ ->
            False


isPinHole : ConnectionType -> Bool
isPinHole connType =
    case connType of
        TechnicPinFemale _ ->
            True

        _ ->
            False


isWheel : ConnectionType -> Bool
isWheel connType =
    case connType of
        WheelRim _ ->
            True

        WheelTire _ ->
            True

        _ ->
            False


{-| The local shaft axis of a part: its first axle or pin male point's normal,
else local X.
-}
shaftAxis : String -> Vec3
shaftAxis file =
    Connectivity.knownCatalogPart file
        |> Maybe.andThen (.connections >> List.filter (.connType >> isMaleShaft) >> List.head)
        |> Maybe.map .normal
        |> Maybe.withDefault (Vec3.vec3 1 0 0)


{-| Walk a model's lines (into loaded sub-files) and collect every placement of
a spec'd part. Part names match by `Connectivity.canonicalPart`, so case, `\\`
paths and moved names do not matter.
-}
extractComponents : List ComponentSpec -> List LDrawLine -> PartCache -> List ComponentInstance
extractComponents specs lines cache =
    walkLines specs lines cache 15 Mat4.identity []
        |> List.reverse


walkLines : List ComponentSpec -> List LDrawLine -> PartCache -> Int -> Mat4 -> List ComponentInstance -> List ComponentInstance
walkLines specs lines cache parentColor worldMat acc =
    List.foldl (walkLine specs cache parentColor worldMat) acc lines


walkLine : List ComponentSpec -> PartCache -> Int -> Mat4 -> LDrawLine -> List ComponentInstance -> List ComponentInstance
walkLine specs cache parentColor worldMat line acc =
    case line of
        SubFileRef { file, transform, color } ->
            let
                combinedMat =
                    Mat4.mul worldMat transform

                childColor =
                    if color == 16 || color == -1 then
                        parentColor

                    else
                        color
            in
            case matchSpec specs file of
                Just spec ->
                    let
                        origin =
                            Mat4.transform combinedMat (Vec3.vec3 0 0 0)

                        axisEnd =
                            Mat4.transform combinedMat (shaftAxis file)

                        rawAxis =
                            Vec3.sub axisEnd origin

                        axisLen =
                            Vec3.length rawAxis

                        axis =
                            if axisLen < 1.0e-6 then
                                Vec3.vec3 1 0 0

                            else
                                Vec3.scale (1 / axisLen) rawAxis
                    in
                    { kind = spec.kind
                    , partFile = spec.partFile
                    , color = childColor
                    , worldPosition = origin
                    , worldAxis = axis
                    , worldMatrix = combinedMat
                    }
                        :: acc

                Nothing ->
                    case Dict.get file cache of
                        Just (Loaded subLines) ->
                            walkLines specs subLines cache childColor combinedMat acc

                        _ ->
                            acc

        _ ->
            acc


matchSpec : List ComponentSpec -> String -> Maybe ComponentSpec
matchSpec specs file =
    let
        canonicalFile =
            Connectivity.canonicalPart file ++ ".dat"
    in
    specs
        |> List.filter (\spec -> spec.partFile == file || spec.partFile == canonicalFile)
        |> List.head
