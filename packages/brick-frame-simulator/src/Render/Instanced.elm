module Render.Instanced exposing
    ( InstancedScene, PartMesh, Placement, ProxyChunk, RawPlacement, PartKey
    , Detail(..)
    , build, extractPlacements, chunkKeyFor
    , buildFrom, replaceSource, removeSource
    , render, visiblePlacements, detailFor
    , Frustum, frustumFromMatrix, sphereInFrustum, projectedRadiusPx
    , triangleBudgetExceeded
    , renderMatrix, retarget
    , renderWithGhost
    )

{-| Instanced rendering of large LDraw models.

`Render.Scene` bakes every world transform into the vertex buffers, which
produces one flat mesh per model. That is fine for a few hundred parts and
impossible for a few thousand: a city-scale model expands to millions of
triangles, all of them near-duplicates of a couple of hundred distinct parts.

This module inverts that. Each distinct **part** is flattened **once**, in its
own local space (`LDraw.Geometry.localOptions`), and every placement of it
becomes a `WebGL.Entity` carrying its own `modelMatrix` and `instanceColor`.

For a 22,750-part model this is a ~47× reduction in resident geometry:

    baked world-space   10,911,354 triangles, 3 meshes
    instanced              232,242 triangles, 202 meshes

Colour is deliberately kept off the geometry. Keying meshes by part _and_
colour is the obvious first move and costs dearly: a model uses a part in
roughly five colours on average, so it multiplies the largest buffer in the
scene fivefold — on this model, 1,092,318 baked triangles instead of 232,242.
Instead `Render.Mesh.Vertex` carries an `inherit` flag and the vertex shader
blends in the placement's colour only where LDraw colour 16 was inherited all
the way down, which leaves printed and multi-colour parts correct.

The cost moves from memory to draw calls, so the renderer culls hard:

1.  **Frustum culling** against each placement's world bounding sphere.
2.  **Screen-size bands** (`Detail`), because the edge and conditional-line
    passes are far more expensive per line than the triangle pass and are
    invisible on a part only a few pixels across.
3.  **Merged proxy chunks** for placements too small to resolve. Culling alone
    cannot rescue a fully zoomed-out view: at that scale a 1×1 plate is still
    around six pixels, so nothing is small enough to simply drop, and every
    placement is inside the frustum. Instead each such placement contributes a
    twelve-triangle box of its own colour, pre-merged by spatial cell, turning
    tens of thousands of draw calls into a few dozen.


## Coordinate handling

Part meshes stay in LDraw's Y-down space. The Y-up conversion is folded into
every placement matrix as `Mat4.makeScale3 1 -1 -1`. That matrix has
determinant +1 — a rotation, not a reflection — so it does not disturb triangle
winding.

Placements whose own transform has a **negative** determinant (mirrored
sub-models, which LDraw models use heavily) do invert winding, so `flipped` is
recorded per placement and the cull face is switched accordingly.

@docs InstancedScene, PartMesh, Placement, ProxyChunk, RawPlacement, PartKey
@docs Detail
@docs build, extractPlacements, chunkKeyFor
@docs buildFrom, replaceSource, removeSource
@docs render, visiblePlacements, detailFor
@docs Frustum, frustumFromMatrix, sphereInFrustum, projectedRadiusPx
@docs triangleBudgetExceeded
@docs renderMatrix, retarget

-}

import Dict exposing (Dict)
import LDraw.ColorData as ColorData
import LDraw.Colors as Colors
import LDraw.Geometry as Geometry
import LDraw.Resolve exposing (PartCache, PartStatus(..))
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Math.Vector4 exposing (Vec4)
import Render.Camera as Camera exposing (Camera)
import Render.EdgeShader as EdgeShader exposing (ConditionalVertex, EdgeVertex)
import Render.Mesh exposing (Vertex)
import Render.Scene as Scene
import Render.Shader as Shader
import Render.Style as Style
import Set exposing (Set)
import WebGL
import WebGL.Settings
import WebGL.Settings.Blend as Blend
import WebGL.Settings.DepthTest as DepthTest



-- ── Types ─────────────────────────────────────────────────────────────────────


{-| Identifies one distinct part file. Everything is keyed by this alone —
colour lives on the placement, not in the geometry.

A part that mixes inherited and hard-coded colours (a printed tile, say) still
bakes once: `LDraw.Geometry` flags the inherited surfaces per vertex and the
shader substitutes `instanceColor` only into those. On a typical model a part
appears in around five colours, so keying geometry by colour would multiply the
scene's largest buffer by five for no visible difference.

-}
type alias PartKey =
    String


{-| All geometry for one distinct part, in local LDraw space.

The edge buffers are colourless by construction — `LDraw.Geometry` keeps only
positions for type-2 and type-5 lines, and the stroke colour is the `edgeColor`
uniform — and the triangle buffer is re-coloured per placement by the shader, so
the whole record is shared across every colour the part is placed in.

`surface` keeps the triangles on the CPU side so a click can be tested against
the part's real shape rather than its (often mostly empty) bounding box. It is
the list `WebGL.triangles` already holds on to, so it costs no extra memory.

-}
type alias PartMesh =
    { triangles : WebGL.Mesh Vertex
    , lines : WebGL.Mesh EdgeVertex
    , conditionals : WebGL.Mesh ConditionalVertex
    , boundsMin : Vec3
    , boundsMax : Vec3
    , localCenter : Vec3
    , localRadius : Float
    , bfcCertified : Bool
    , surface : List ( Vertex, Vertex, Vertex )
    }


{-| A part reference located in the model tree, before its geometry is known.
-}
type alias RawPlacement =
    { part : PartKey
    , color : Int
    , matrix : Mat4
    }


{-| A placement ready to draw: its model matrix and the culling data derived
from the part's local bounds.

`source` says where the placement came from, so an editor can swap out one
document placement (which may expand to many instances when it references a
submodel) without rebuilding the scene. It is `-1` for scenes made by `build`.

`finish` is the finish of `color`'s LDraw code, which the path tracer's
snapshot uses for the vertices that inherited that colour.

-}
type alias Placement =
    { source : Int
    , part : PartKey
    , matrix : Mat4
    , color : Vec4
    , finish : ColorData.Finish
    , center : Vec3
    , radius : Float
    , flipped : Bool
    }


{-| Every placement in one spatial cell, merged into a single box mesh.

Drawn in place of the individual placements once they are too small to resolve.

-}
type alias ProxyChunk =
    { mesh : WebGL.Mesh Vertex
    , center : Vec3
    , radius : Float
    }


{-| A whole model prepared for instanced drawing.
-}
type alias InstancedScene =
    { parts : Dict PartKey PartMesh
    , placements : List Placement
    , proxyChunks : List ProxyChunk
    , chunkCell : Float
    , chunkIndex : Dict ( Int, Int, Int ) ProxyChunk
    , chunkList : List ( ( Int, Int, Int ), ProxyChunk )
    , boundsMin : Vec3
    , boundsMax : Vec3
    }


{-| How much of a placement to draw, chosen from its size on screen.

  - `Near` — full geometry: triangles, edge lines and conditional lines.
  - `Mid` — triangles and edge lines; conditional lines dropped.
  - `Far` — too small to resolve; drawn by the proxy pass, not per placement.

Conditional lines are dropped first on purpose: `EdgeShader.ConditionalVertex`
carries seven `Vec3` attributes per vertex against six for a triangle vertex's
worth of data, making it the most expensive buffer in the pipeline.

-}
type Detail
    = Near
    | Mid
    | Far


{-| Six clip-space planes, each `(a, b, c, d)` with inside meaning
`a*x + b*y + c*z + d >= 0`.
-}
type alias Frustum =
    List ( Vec3, Float )



-- ── Constants ─────────────────────────────────────────────────────────────────


{-| Screen diameter, in pixels, above which a placement keeps its conditional
lines. Below this the smoothing they provide is not resolvable.
-}
nearPixels : Float
nearPixels =
    64.0


{-| Screen diameter, in pixels, above which a placement is drawn with its real
mesh. Below it the placement is `Far` and belongs to the proxy pass.

Measured against a bounding-sphere diameter, which is the box's space diagonal
and so overstates the apparent size by roughly half. A 2×4 brick reaches this
threshold at about the point its studs stop being distinguishable, which is
where a plain coloured box becomes an honest substitute.

-}
midPixels : Float
midPixels =
    24.0


{-| Vertical field of view of `Render.Camera.projectionMatrix`, in radians.
Used to convert a world radius into a pixel radius.
-}
fovY : Float
fovY =
    degrees Camera.fovYDegrees


{-| Converts LDraw Y-down space to the Y-up convention used for rendering.
Determinant is +1, so triangle winding is preserved.
-}
yUpFlip : Mat4
yUpFlip =
    Mat4.makeScale3 1 -1 -1



-- ── Building ──────────────────────────────────────────────────────────────────


{-| Walk a model tree and collect every leaf part reference with its world
transform.

    extractPlacements submodels lines cache rootColor

`submodels` is the set of file names that came from the enclosing MPD archive.
Those are recursed into; every other reference is a library part and becomes a
placement. This is what keeps the result at one entry per physical brick rather
than one per primitive.

Colour code 16 (and Studio's -1) inherits from the enclosing reference, matching
`LDraw.Geometry`.

-}
extractPlacements : Set String -> List LDrawLine -> PartCache -> Int -> List RawPlacement
extractPlacements submodels lines cache rootColor =
    collectPlacements submodels cache rootColor Mat4.identity 0 lines []
        |> List.reverse


collectPlacements :
    Set String
    -> PartCache
    -> Int
    -> Mat4
    -> Int
    -> List LDrawLine
    -> List RawPlacement
    -> List RawPlacement
collectPlacements submodels cache parentColor transform depth lines acc =
    List.foldl (collectPlacement submodels cache parentColor transform depth) acc lines


collectPlacement :
    Set String
    -> PartCache
    -> Int
    -> Mat4
    -> Int
    -> LDrawLine
    -> List RawPlacement
    -> List RawPlacement
collectPlacement submodels cache parentColor transform depth line acc =
    case line of
        SubFileRef ref ->
            let
                childColor =
                    if ref.color == 16 || ref.color == -1 then
                        parentColor

                    else
                        ref.color

                childTransform =
                    Mat4.mul transform ref.transform
            in
            if Set.member ref.file submodels && depth < maxSubmodelDepth then
                case Dict.get ref.file cache of
                    Just (Loaded subLines) ->
                        collectPlacements submodels cache childColor childTransform (depth + 1) subLines acc

                    _ ->
                        acc

            else
                { part = ref.file
                , color = childColor
                , matrix = childTransform
                }
                    :: acc

        _ ->
            acc


{-| Guards against an MPD that references itself, directly or in a cycle.
-}
maxSubmodelDepth : Int
maxSubmodelDepth =
    32


{-| Build the drawable scene from raw placements and a populated part cache.

Placements whose part is missing from the cache are dropped, matching
`LDraw.Geometry.flatten`'s silent-skip behaviour.

-}
build : PartCache -> List RawPlacement -> InstancedScene
build cache raws =
    buildFrom cache (List.map (Tuple.pair -1) raws)


{-| Like `build`, with each raw placement tagged with the source it came from
so that `replaceSource` can later swap it out.
-}
buildFrom : PartCache -> List ( Int, RawPlacement ) -> InstancedScene
buildFrom cache sourced =
    let
        parts =
            List.foldl (\( _, raw ) acc -> addPartMesh cache raw acc) Dict.empty sourced

        placements =
            List.filterMap (\( source, raw ) -> toPlacement parts source raw) sourced

        ( boundsMin, boundsMax ) =
            boundsOf placements

        cell =
            chunkCellSize boundsMin boundsMax

        chunkIndex =
            buildChunkIndex parts cell placements
    in
    { parts = parts
    , placements = placements
    , proxyChunks = Dict.values chunkIndex
    , chunkCell = cell
    , chunkIndex = chunkIndex
    , chunkList = Dict.toList chunkIndex
    , boundsMin = boundsMin
    , boundsMax = boundsMax
    }


{-| Replace everything that came from one document placement.

Removes the scene's placements with this `source` and adds `raws` in their
place, so it covers adding (nothing to remove), moving or recolouring (same
part, new matrix) and changing the part. Only the part meshes the new
placements need are built, and only the proxy cells the old and new placements
touch are rebuilt; the rest of the scene is shared with the input.

Placements whose part is not yet in the cache are skipped, as in `build`.

-}
replaceSource : PartCache -> Int -> List RawPlacement -> InstancedScene -> InstancedScene
replaceSource cache source raws scene =
    let
        ( removed, kept ) =
            List.partition (\p -> p.source == source) scene.placements

        parts =
            List.foldl (addPartMesh cache) scene.parts raws

        added =
            List.filterMap (toPlacement parts source) raws

        placements =
            kept ++ added

        dirtyKeys =
            (removed ++ added)
                |> List.map (\p -> chunkKeyFor scene.chunkCell p.center)
                |> dedupe

        chunkIndex =
            List.foldl (rebuildChunk parts scene.chunkCell placements) scene.chunkIndex dirtyKeys

        ( boundsMin, boundsMax ) =
            boundsOf placements
    in
    { scene
        | parts = parts
        , placements = placements
        , proxyChunks = Dict.values chunkIndex
        , chunkIndex = chunkIndex
        , chunkList = Dict.toList chunkIndex
        , boundsMin = boundsMin
        , boundsMax = boundsMax
    }


{-| Drop everything that came from one document placement.
-}
removeSource : Int -> InstancedScene -> InstancedScene
removeSource source scene =
    replaceSource Dict.empty source [] scene


boundsOf : List Placement -> ( Vec3, Vec3 )
boundsOf placements =
    ( List.foldl (\p acc -> minVec acc (Vec3.sub p.center (uniformVec p.radius))) hugeVec placements
    , List.foldl (\p acc -> maxVec acc (Vec3.add p.center (uniformVec p.radius))) (Vec3.negate hugeVec) placements
    )


dedupe : List comparable -> List comparable
dedupe items =
    List.foldl
        (\item acc ->
            if List.member item acc then
                acc

            else
                item :: acc
        )
        []
        items


addPartMesh : PartCache -> RawPlacement -> Dict PartKey PartMesh -> Dict PartKey PartMesh
addPartMesh cache raw parts =
    if Dict.member raw.part parts then
        parts

    else
        case Dict.get raw.part cache of
            Just (Loaded partLines) ->
                Dict.insert raw.part (buildPartMesh cache partLines) parts

            _ ->
                parts


{-| Flatten one part in local space, once.

The colour passed to `flattenWith` is code 16, so any surface that inherits ends
up flagged for `instanceColor` substitution; surfaces with a hard-coded colour
keep it. Nothing here depends on the colours the part is actually placed in.

-}
buildPartMesh : PartCache -> List LDrawLine -> PartMesh
buildPartMesh cache partLines =
    let
        geom =
            Geometry.flattenWith Geometry.localOptions partLines cache 16 Mat4.identity

        bounds =
            List.foldl
                (\( a, b, c ) acc -> growBounds a.position (growBounds b.position (growBounds c.position acc)))
                (List.foldl (\( a, b ) acc -> growBounds a (growBounds b acc)) emptyBounds geom.lines)
                geom.triangles

        center =
            Vec3.scale 0.5 (Vec3.add bounds.min bounds.max)
    in
    { triangles = WebGL.triangles geom.triangles
    , lines = WebGL.triangles (List.concatMap lineToQuad geom.lines)
    , conditionals = WebGL.triangles (List.concatMap Scene.conditionalToQuad geom.conditionalLines)
    , boundsMin = bounds.min
    , boundsMax = bounds.max
    , localCenter = center
    , localRadius = 0.5 * Vec3.length (Vec3.sub bounds.max bounds.min)
    , bfcCertified = geom.bfcCertified
    , surface = geom.triangles
    }


{-| Attach the world bounding sphere and winding flag a raw placement needs
before it can be culled and drawn.
-}
toPlacement : Dict PartKey PartMesh -> Int -> RawPlacement -> Maybe Placement
toPlacement parts source raw =
    Dict.get raw.part parts
        |> Maybe.map
            (\mesh ->
                -- Extraction already resolved inheritance, so the code is
                -- concrete here and the parent argument goes unused; this is a
                -- plain lookup that still normalises Studio's colour offsets.
                placementFor mesh source raw.part (Colors.toVec4 (Colors.resolveColor raw.color raw.color)) (Colors.finishOf raw.color) raw.matrix
            )


{-| The render-space matrix of a placement, given its document-space (LDraw,
Y-down) matrix. Every placement the scene draws goes through this conversion.
-}
renderMatrix : Mat4 -> Mat4
renderMatrix docMatrix =
    Mat4.mul yUpFlip docMatrix


{-| The placement moved to a new document-space matrix, with its culling data
recomputed from the part's mesh. Its source, part and colour are kept. `Nothing`
when the part has no mesh in `parts`.
-}
retarget : Dict PartKey PartMesh -> Mat4 -> Placement -> Maybe Placement
retarget parts docMatrix placement =
    Dict.get placement.part parts
        |> Maybe.map (\mesh -> placementFor mesh placement.source placement.part placement.color placement.finish docMatrix)


placementFor : PartMesh -> Int -> PartKey -> Vec4 -> ColorData.Finish -> Mat4 -> Placement
placementFor mesh source part color finish docMatrix =
    let
        matrix =
            renderMatrix docMatrix
    in
    { source = source
    , part = part
    , matrix = matrix
    , color = color
    , finish = finish
    , center = Mat4.transform matrix mesh.localCenter
    , radius = mesh.localRadius * maxScale matrix
    , flipped = determinant3 matrix < 0
    }



-- ── Proxy chunks ──────────────────────────────────────────────────────────────


{-| Merge every placement's bounding box into one mesh per spatial cell.

Built eagerly with the scene. A `Far` placement contributes 12 triangles here
instead of a draw call of its own, so a 22,750-part model costs roughly 273,000
proxy triangles across a few dozen meshes — the same order as the part meshes it
stands in for, and a draw-call count the GPU does not notice.

-}
buildChunkIndex : Dict PartKey PartMesh -> Float -> List Placement -> Dict ( Int, Int, Int ) ProxyChunk
buildChunkIndex parts cell placements =
    placements
        |> List.foldl (groupByChunk parts cell) Dict.empty
        |> Dict.toList
        |> List.filterMap (\( key, triangles ) -> toProxyChunk triangles |> Maybe.map (Tuple.pair key))
        |> Dict.fromList


{-| Rebuild one proxy cell from the placements that fall in it, or drop it when
it has none left.
-}
rebuildChunk :
    Dict PartKey PartMesh
    -> Float
    -> List Placement
    -> ( Int, Int, Int )
    -> Dict ( Int, Int, Int ) ProxyChunk
    -> Dict ( Int, Int, Int ) ProxyChunk
rebuildChunk parts cell placements key index =
    let
        members =
            List.filter (\p -> chunkKeyFor cell p.center == key) placements

        triangles =
            Dict.get key (List.foldl (groupByChunk parts cell) Dict.empty members)
                |> Maybe.withDefault []
    in
    case toProxyChunk triangles of
        Just chunk ->
            Dict.insert key chunk index

        Nothing ->
            Dict.remove key index


minChunkCellSize : Float
minChunkCellSize =
    200.0


{-| Edge length of one spatial cell, chosen so the model's longest axis is cut
into `chunkDivisions` slices. Flat models such as a city layout leave the
vertical axis as a single slice, which is what we want.
-}
chunkCellSize : Vec3 -> Vec3 -> Float
chunkCellSize boundsMin boundsMax =
    let
        extent =
            Vec3.sub boundsMax boundsMin

        longest =
            List.foldl max 0 [ Vec3.getX extent, Vec3.getY extent, Vec3.getZ extent ]
    in
    max minChunkCellSize (longest / toFloat chunkDivisions)


{-| Slices per axis for proxy chunking. Six gives a few dozen occupied cells on
a typical flat layout: coarse enough to keep draw calls low, fine enough that
frustum-culling whole chunks still pays off when zoomed part way in.
-}
chunkDivisions : Int
chunkDivisions =
    6


{-| Integer cell coordinates a world position falls into.
-}
chunkKeyFor : Float -> Vec3 -> ( Int, Int, Int )
chunkKeyFor cell p =
    ( floor (Vec3.getX p / cell)
    , floor (Vec3.getY p / cell)
    , floor (Vec3.getZ p / cell)
    )


groupByChunk :
    Dict PartKey PartMesh
    -> Float
    -> Placement
    -> Dict ( Int, Int, Int ) (List ( Vertex, Vertex, Vertex ))
    -> Dict ( Int, Int, Int ) (List ( Vertex, Vertex, Vertex ))
groupByChunk parts cell placement chunks =
    case Dict.get placement.part parts of
        Nothing ->
            chunks

        Just mesh ->
            Dict.update (chunkKeyFor cell placement.center)
                (\existing ->
                    Just (boxTriangles placement mesh ++ Maybe.withDefault [] existing)
                )
                chunks


toProxyChunk : List ( Vertex, Vertex, Vertex ) -> Maybe ProxyChunk
toProxyChunk triangles =
    if List.isEmpty triangles then
        Nothing

    else
        let
            bounds =
                List.foldl
                    (\( a, b, c ) acc -> growBounds a.position (growBounds b.position (growBounds c.position acc)))
                    emptyBounds
                    triangles
        in
        Just
            { mesh = WebGL.triangles triangles
            , center = Vec3.scale 0.5 (Vec3.add bounds.min bounds.max)
            , radius = 0.5 * Vec3.length (Vec3.sub bounds.max bounds.min)
            }


{-| The 12 triangles of a placement's bounding box, in world space and in the
placement's colour, with outward per-face normals.
-}
boxTriangles : Placement -> PartMesh -> List ( Vertex, Vertex, Vertex )
boxTriangles placement mesh =
    let
        corner xs ys zs =
            Mat4.transform placement.matrix
                (vec3
                    (pick xs (Vec3.getX mesh.boundsMin) (Vec3.getX mesh.boundsMax))
                    (pick ys (Vec3.getY mesh.boundsMin) (Vec3.getY mesh.boundsMax))
                    (pick zs (Vec3.getZ mesh.boundsMin) (Vec3.getZ mesh.boundsMax))
                )

        pick high lo hi =
            if high then
                hi

            else
                lo

        -- Corner naming: c<x><y><z>, True = the max side of that axis.
        c000 =
            corner False False False

        c100 =
            corner True False False

        c110 =
            corner True True False

        c010 =
            corner False True False

        c001 =
            corner False False True

        c101 =
            corner True False True

        c111 =
            corner True True True

        c011 =
            corner False True True

        -- Winding is chosen so each face's normal points away from the box; a
        -- mirrored placement reverses that, so the quad order flips with it.
        quad a b c d =
            if placement.flipped then
                [ faceTriangle placement.color a c b, faceTriangle placement.color a d c ]

            else
                [ faceTriangle placement.color a b c, faceTriangle placement.color a c d ]
    in
    List.concat
        [ quad c001 c101 c111 c011 -- +Z
        , quad c100 c000 c010 c110 -- -Z
        , quad c101 c100 c110 c111 -- +X
        , quad c000 c001 c011 c010 -- -X
        , quad c010 c011 c111 c110 -- +Y
        , quad c000 c100 c101 c001 -- -Y
        ]


faceTriangle : Vec4 -> Vec3 -> Vec3 -> Vec3 -> ( Vertex, Vertex, Vertex )
faceTriangle color a b c =
    let
        normal =
            normalizeSafe (Vec3.cross (Vec3.sub b a) (Vec3.sub c a))
    in
    -- inherit = 0: the placement's colour is already baked into the box.
    ( { position = a, normal = normal, color = color, inherit = 0 }
    , { position = b, normal = normal, color = color, inherit = 0 }
    , { position = c, normal = normal, color = color, inherit = 0 }
    )


normalizeSafe : Vec3 -> Vec3
normalizeSafe v =
    if Vec3.length v < 1.0e-8 then
        vec3 0 1 0

    else
        Vec3.normalize v



-- ── Transform helpers ─────────────────────────────────────────────────────────


{-| Largest column length of the upper-left 3×3 block: how much the transform
can stretch a radius.
-}
maxScale : Mat4 -> Float
maxScale mat =
    let
        m =
            Mat4.toRecord mat
    in
    sqrt
        (List.foldl max
            0
            [ (m.m11 * m.m11) + (m.m21 * m.m21) + (m.m31 * m.m31)
            , (m.m12 * m.m12) + (m.m22 * m.m22) + (m.m32 * m.m32)
            , (m.m13 * m.m13) + (m.m23 * m.m23) + (m.m33 * m.m33)
            ]
        )


determinant3 : Mat4 -> Float
determinant3 mat =
    let
        m =
            Mat4.toRecord mat
    in
    (m.m11 * ((m.m22 * m.m33) - (m.m23 * m.m32)))
        - (m.m12 * ((m.m21 * m.m33) - (m.m23 * m.m31)))
        + (m.m13 * ((m.m21 * m.m32) - (m.m22 * m.m31)))



-- ── Culling ───────────────────────────────────────────────────────────────────


{-| Extract the six frustum planes from a combined `projection * view` matrix
(Gribb–Hartmann). Normals point inward, so a point is inside every plane when
each `dot normal p + d >= 0`.
-}
frustumFromMatrix : Mat4 -> Frustum
frustumFromMatrix mat =
    let
        m =
            Mat4.toRecord mat

        plane a b c d =
            let
                normal =
                    vec3 a b c

                len =
                    Vec3.length normal
            in
            if len < 1.0e-8 then
                ( vec3 0 0 1, 0 )

            else
                ( Vec3.scale (1 / len) normal, d / len )
    in
    [ plane (m.m41 + m.m11) (m.m42 + m.m12) (m.m43 + m.m13) (m.m44 + m.m14)
    , plane (m.m41 - m.m11) (m.m42 - m.m12) (m.m43 - m.m13) (m.m44 - m.m14)
    , plane (m.m41 + m.m21) (m.m42 + m.m22) (m.m43 + m.m23) (m.m44 + m.m24)
    , plane (m.m41 - m.m21) (m.m42 - m.m22) (m.m43 - m.m23) (m.m44 - m.m24)
    , plane (m.m41 + m.m31) (m.m42 + m.m32) (m.m43 + m.m33) (m.m44 + m.m34)
    , plane (m.m41 - m.m31) (m.m42 - m.m32) (m.m43 - m.m33) (m.m44 - m.m34)
    ]


{-| Whether a world-space bounding sphere touches the frustum at all.
-}
sphereInFrustum : Frustum -> Vec3 -> Float -> Bool
sphereInFrustum planes center radius =
    List.all (\( normal, d ) -> Vec3.dot normal center + d >= -radius) planes


{-| Radius of a world-space sphere once projected, in pixels.

Uses the vertical field of view fixed by `Render.Camera.projectionMatrix`.
Distances at or inside the sphere return a huge value so a placement the camera
sits inside is never culled as too small.

-}
projectedRadiusPx : Float -> Float -> Float -> Float
projectedRadiusPx viewportHeight eyeDistance radius =
    if eyeDistance <= radius then
        1.0e9

    else
        radius / eyeDistance * (viewportHeight / (2 * tan (fovY / 2)))


{-| Pick the detail band for a placement from its projected size.

There is deliberately no hysteresis here, unlike `Gear.Lod`. A gear is a handful
of objects whose LOD is re-evaluated as it rotates; placements number in the
tens of thousands and their band is a pure function of a static camera, so a
settled view yields a settled answer. Keeping per-placement previous state would
cost a dictionary update per placement per frame to prevent flicker that only
occurs while the camera is already moving — which is when
`Render.Instanced` is being asked for coarser output anyway.

-}
detailFor : Float -> Detail
detailFor pixelDiameter =
    if pixelDiameter >= nearPixels then
        Near

    else if pixelDiameter >= midPixels then
        Mid

    else
        Far


{-| Placements that survive frustum culling, paired with their detail band.

    visiblePlacements { viewProjection, eye, viewportHeight, coarsen } scene

`coarsen` drops everything one band, for use while the camera is moving.

-}
visiblePlacements :
    { viewProjection : Mat4
    , eye : Vec3
    , viewportHeight : Float
    , coarsen : Bool
    }
    -> InstancedScene
    -> List ( Placement, Detail )
visiblePlacements config scene =
    let
        frustum =
            frustumFromMatrix config.viewProjection
    in
    List.filterMap
        (\placement ->
            if sphereInFrustum frustum placement.center placement.radius then
                let
                    diameter =
                        2
                            * projectedRadiusPx config.viewportHeight
                                (Vec3.distance config.eye placement.center)
                                placement.radius
                in
                Just ( placement, coarsenBy config.coarsen (detailFor diameter) )

            else
                Nothing
        )
        scene.placements


coarsenBy : Bool -> Detail -> Detail
coarsenBy active detail =
    if not active then
        detail

    else
        case detail of
            Near ->
                Mid

            Mid ->
                Far

            Far ->
                Far



-- ── Rendering ─────────────────────────────────────────────────────────────────


{-| Draw an instanced scene.

    render { camera, style, width, height, coarsen } scene

Returns one entity per visible placement per active pass. `Far` placements
belong to the merged proxy pass, except in a cell that also holds a resolved
placement, where they draw their surfaces only.

-}
render :
    { camera : Camera
    , style : Style.Style
    , width : Int
    , height : Int
    , coarsen : Bool
    }
    -> InstancedScene
    -> List WebGL.Entity
render config scene =
    renderWithGhost
        { camera = config.camera
        , style = config.style
        , width = config.width
        , height = config.height
        , coarsen = config.coarsen
        , activeSources = Nothing
        }
        scene


{-| Draw an instanced scene, with optional ghost shading for background context geometry.
Placements matching `activeSources` render normally; all other placements render with
ghost shading (`u_ghostMode = 1.0`, `u_ghostAlpha = 0.25`, alpha blended).
-}
renderWithGhost :
    { camera : Camera
    , style : Style.Style
    , width : Int
    , height : Int
    , coarsen : Bool
    , activeSources : Maybe (Set Int)
    }
    -> InstancedScene
    -> List WebGL.Entity
renderWithGhost config scene =
    let
        style =
            Style.clampStyle config.style

        aspect =
            toFloat config.width / toFloat config.height

        viewMat =
            Camera.viewMatrix config.camera

        projMat =
            Camera.projectionMatrix aspect
                (Camera.nearPlane config.camera)
                (Camera.farPlane config.camera)

        eye =
            Camera.position config.camera

        viewProjection =
            Mat4.mul projMat viewMat

        frustum =
            frustumFromMatrix viewProjection

        visible =
            visiblePlacements
                { viewProjection = viewProjection
                , eye = eye
                , viewportHeight = toFloat config.height
                , coarsen = config.coarsen
                }
                scene

        isGhost placement =
            case config.activeSources of
                Just sources ->
                    not (Set.member placement.source sources)

                Nothing ->
                    False

        triangleUniforms modelMat instanceColor finish ghost =
            let
                metallic =
                    case finish of
                        ColorData.Chrome ->
                            1.0

                        ColorData.Metal ->
                            0.85

                        ColorData.Pearl ->
                            0.5

                        _ ->
                            0.0
            in
            { modelMatrix = modelMat
            , viewMatrix = viewMat
            , projectionMatrix = projMat
            , viewPosition = eye
            , lightDirection = style.lightDirection
            , instanceColor = instanceColor
            , ambientStrength = style.ambientStrength
            , lightStrength = style.lightStrength
            , specularStrength = style.specularStrength
            , specularPower = style.specularPower
            , rimStrength = style.rimStrength
            , rimPower = style.rimPower
            , vibrance = style.vibrance
            , metallic = metallic
            , u_ghostMode =
                if ghost then
                    1.0

                else
                    0.0
            , u_ghostAlpha =
                if ghost then
                    0.25

                else
                    1.0
            }

        edgeUniforms modelMat =
            { modelMatrix = modelMat
            , viewMatrix = viewMat
            , projectionMatrix = projMat
            , edgeColor = style.edgeColor
            , viewportWidth = toFloat config.width
            , viewportHeight = toFloat config.height
            , lineWidth = style.edgeWidth
            }

        conditionalUniforms modelMat =
            { modelMatrix = modelMat
            , viewMatrix = viewMat
            , projectionMatrix = projMat
            , edgeColor = style.edgeColor
            , viewportWidth = toFloat config.width
            , viewportHeight = toFloat config.height
            , lineWidth = style.edgeWidth
            , eyePosition = eye
            }

        proxyGhost =
            config.activeSources /= Nothing

        -- Cells holding a placement big enough to draw for real. Their merged
        -- boxes would swallow it — a wheel or a slope sits inside its own
        -- bounding box — so these cells draw their small members one by one.
        resolvedCells =
            List.foldl
                (\( placement, detail ) cells ->
                    if detail == Far then
                        cells

                    else
                        Set.insert (chunkKeyFor scene.chunkCell placement.center) cells
                )
                Set.empty
                visible
    in
    proxyEntities frustum resolvedCells (triangleUniforms Mat4.identity Shader.noInstanceColor ColorData.Solid proxyGhost) proxyGhost scene
        ++ List.concatMap (placementEntities isGhost resolvedCells scene triangleUniforms edgeUniforms conditionalUniforms) visible


{-| Draw the merged proxy chunks that stand in for `Far` placements.

A chunk is drawn only while every placement of it in view is `Far`. Relying on
the depth buffer to hide a box behind the real part only works for parts that
are boxes: anything else — a wheel, a slope, a Technic beam with holes — sits
inside its own bounding box and is covered by it, leaving a grey slab with the
part's edge lines showing through. Cells in `resolvedCells` therefore draw their
`Far` members individually instead (see `placementEntities`). Boxes are always
wound outward by `boxTriangles`, so back-face culling is unconditional here.

-}
proxyEntities : Frustum -> Set ( Int, Int, Int ) -> Shader.Uniforms -> Bool -> InstancedScene -> List WebGL.Entity
proxyEntities frustum resolvedCells uniforms isGhost scene =
    let
        settings =
            if isGhost then
                [ DepthTest.default
                , WebGL.Settings.cullFace WebGL.Settings.back
                , Blend.add Blend.srcAlpha Blend.oneMinusSrcAlpha
                ]

            else
                [ DepthTest.default, WebGL.Settings.cullFace WebGL.Settings.back ]
    in
    scene.chunkList
        |> List.filterMap
            (\( key, chunk ) ->
                if not (Set.member key resolvedCells) && sphereInFrustum frustum chunk.center chunk.radius then
                    Just
                        (WebGL.entityWith
                            settings
                            Shader.vertexShader
                            Shader.fragmentShader
                            chunk.mesh
                            uniforms
                        )

                else
                    Nothing
            )


placementEntities :
    (Placement -> Bool)
    -> Set ( Int, Int, Int )
    -> InstancedScene
    -> (Mat4 -> Vec4 -> ColorData.Finish -> Bool -> Shader.Uniforms)
    -> (Mat4 -> EdgeShader.Uniforms)
    -> (Mat4 -> EdgeShader.ConditionalUniforms)
    -> ( Placement, Detail )
    -> List WebGL.Entity
placementEntities isGhost resolvedCells scene triangleUniforms edgeUniforms conditionalUniforms ( placement, detail ) =
    let
        drawnByProxy =
            detail == Far && not (Set.member (chunkKeyFor scene.chunkCell placement.center) resolvedCells)
    in
    case ( drawnByProxy, Dict.get placement.part scene.parts ) of
        ( True, _ ) ->
            []

        ( _, Nothing ) ->
            []

        ( _, Just mesh ) ->
            let
                ghost =
                    isGhost placement

                triangleEntity =
                    WebGL.entityWith
                        (triangleSettings mesh.bfcCertified placement.flipped ghost)
                        Shader.vertexShader
                        Shader.fragmentShader
                        mesh.triangles
                        (triangleUniforms placement.matrix placement.color placement.finish ghost)

                lineEntity =
                    WebGL.entityWith
                        edgeSettings
                        EdgeShader.vertexShader
                        EdgeShader.fragmentShader
                        mesh.lines
                        (edgeUniforms placement.matrix)
            in
            case detail of
                Far ->
                    -- In a cell whose proxy is off: surfaces only, too small for edges.
                    [ triangleEntity ]

                Near ->
                    [ triangleEntity
                    , lineEntity
                    , WebGL.entityWith
                        edgeSettings
                        EdgeShader.conditionalVertexShader
                        EdgeShader.conditionalFragmentShader
                        mesh.conditionals
                        (conditionalUniforms placement.matrix)
                    ]

                _ ->
                    [ triangleEntity, lineEntity ]


{-| Cull the back faces of a BFC-certified part, switching to front faces when
the placement's own transform mirrors it and therefore reverses winding.
-}
triangleSettings : Bool -> Bool -> Bool -> List WebGL.Settings.Setting
triangleSettings bfcCertified flipped isGhost =
    let
        cullSettings =
            if not bfcCertified then
                []

            else if flipped then
                [ WebGL.Settings.cullFace WebGL.Settings.front ]

            else
                [ WebGL.Settings.cullFace WebGL.Settings.back ]

        blendSettings =
            if isGhost then
                [ Blend.add Blend.srcAlpha Blend.oneMinusSrcAlpha ]

            else
                []
    in
    DepthTest.default :: (cullSettings ++ blendSettings)


{-| Matches `Render.Scene`: edges pass at equal depth without writing, and
alpha-blend over the opaque pass.
-}
edgeSettings : List WebGL.Settings.Setting
edgeSettings =
    [ DepthTest.lessOrEqual { write = False, near = 0, far = 1 }
    , Blend.add Blend.srcAlpha Blend.oneMinusSrcAlpha
    ]



-- ── Sizing helpers ────────────────────────────────────────────────────────────


{-| Whether a model is large enough that baking world-space geometry would be
unreasonable, and the instanced path should be used instead.
-}
triangleBudgetExceeded : Int -> Bool
triangleBudgetExceeded count =
    count > instancedThreshold


{-| Placement count above which the instanced renderer takes over. Below it the
baked path in `Render.Scene` is cheaper and is already well tested.
-}
instancedThreshold : Int
instancedThreshold =
    2000



-- ── Internal ──────────────────────────────────────────────────────────────────


{-| Expand a line segment into a screen-aligned quad, mirroring
`Render.Scene`'s private `lineToQuad`.
-}
lineToQuad : ( Vec3, Vec3 ) -> List ( EdgeVertex, EdgeVertex, EdgeVertex )
lineToQuad ( p1, p2 ) =
    let
        v side pos other =
            { position = pos, other = other, side = side }
    in
    [ ( v -1 p1 p2, v 1 p1 p2, v 1 p2 p1 )
    , ( v -1 p1 p2, v 1 p2 p1, v -1 p2 p1 )
    ]


type alias Bounds =
    { min : Vec3, max : Vec3 }


emptyBounds : Bounds
emptyBounds =
    { min = hugeVec, max = Vec3.negate hugeVec }


hugeVec : Vec3
hugeVec =
    vec3 1.0e12 1.0e12 1.0e12


uniformVec : Float -> Vec3
uniformVec n =
    vec3 n n n


growBounds : Vec3 -> Bounds -> Bounds
growBounds p bounds =
    { min = minVec bounds.min p, max = maxVec bounds.max p }


minVec : Vec3 -> Vec3 -> Vec3
minVec a b =
    vec3
        (min (Vec3.getX a) (Vec3.getX b))
        (min (Vec3.getY a) (Vec3.getY b))
        (min (Vec3.getZ a) (Vec3.getZ b))


maxVec : Vec3 -> Vec3 -> Vec3
maxVec a b =
    vec3
        (max (Vec3.getX a) (Vec3.getX b))
        (max (Vec3.getY a) (Vec3.getY b))
        (max (Vec3.getZ a) (Vec3.getZ b))
