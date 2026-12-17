module Gear.Types exposing
    ( GearAxis(..)
    , GearGraph
    , GearHole
    , GearHoleKind(..)
    , GearId
    , GearInstance
    , GearKind(..)
    , GearSpec
    )

{-| Core types for gear detection and simulation.


## Coordinate system

All world positions and matrices use the Y-up coordinate system output by
`LDraw.Geometry.flatten` (LDraw Y-down is negated during flattening).

-}

import Array exposing (Array)
import Dict exposing (Dict)
import Math.Matrix4 exposing (Mat4)
import Math.Vector3 exposing (Vec3)


{-| Gear construction class. `TurntableGear` denotes an annular gear part and
does not imply that the part is itself a freely rotating output (see
`motorCapable` on `GearSpec`).

  - `BevelGear` — a single bevel gear (6589, 4143, 32198a): teeth on one face
    only, so it meshes only at right angles with crossing axles.
  - `DoubleBevelGear` — a double bevel gear (32270, 32269): its teeth work as a
    spur gear on parallel axles and as a bevel gear at right angles.
  - `CrownGear` — the 24T crown gear: face teeth mesh with a spur gear at right
    angles, and its rim teeth mesh like a spur gear on parallel axles.
  - `KnobWheel` — the 4-knob wheel 32072: meshes only with another knob wheel
    on a crossing axle at right angles.

-}
type GearKind
    = SpurGear
    | BevelGear
    | DoubleBevelGear
    | CrownGear
    | WormGear
    | TurntableGear
    | KnobWheel


{-| Local axis around which a gear rotates. Most LDraw gears use local +Z;
the 18938/99009/99010 turntable parts use local +Y.
-}
type GearAxis
    = AxisZ
    | AxisY


{-| Type of an explicitly described hole in a gear's local gear plane.
-}
type GearHoleKind
    = PinHole
    | AxleHole


type alias GearHole =
    { kind : GearHoleKind
    , x : Float
    , y : Float
    }



-- ── GearSpec ──────────────────────────────────────────────────────────────────


{-| Static properties of a known gear part.

  - `partFile` — normalised LDraw filename (lowercase, forward slashes)
  - `teeth` — tooth count for ordinary gears, or screw-start count for worms;
    this value determines the ratio magnitude.
  - `pitchRadius` — distance from axle centre to the pitch circle in LDraw
    units (LDU). Two gears mesh when their world-space axle separation ≈
    pitchRadius1 + pitchRadius2.
  - `kind` — explicit gear construction class; worm behavior never depends on
    a sentinel tooth count.
  - `axis` — local rotation axis from the part's LDraw origin.
  - `motorCapable` — whether this part is a movable gear that may be selected
    as the simulation motor.
  - `rotates` — whether the part is free to rotate in the simulator. The 99009
    turntable base is fixed and false for both `rotates` and `motorCapable`.
  - `holes` — explicitly configured, plane-projected pin/axle-hole centers;
    this is not a full 3D connector descriptor.

-}
type alias GearSpec =
    { partFile : String
    , teeth : Int
    , pitchRadius : Float
    , kind : GearKind
    , axis : GearAxis
    , motorCapable : Bool
    , rotates : Bool
    , holes : List GearHole
    }



-- ── GearId ────────────────────────────────────────────────────────────────────


{-| Unique identifier for a gear instance within a loaded model.
Simply the zero-based index into the `GearGraph.instances` array.
-}
type alias GearId =
    Int



-- ── GearInstance ──────────────────────────────────────────────────────────────


{-| A concrete occurrence of a known gear part within the loaded model.

  - `id` — unique index within the model's gear list
  - `spec` — which gear part this is
  - `worldPosition` — axle centre in Y-up world space
  - `worldMatrix` — full 4×4 world transform (includes rotation, scale)

-}
type alias GearInstance =
    { id : GearId
    , spec : GearSpec
    , color : Int
    , worldPosition : Vec3
    , worldMatrix : Mat4
    }



-- ── GearGraph ─────────────────────────────────────────────────────────────────


{-| The complete gear connectivity for a loaded model.

  - `instances` — all detected gear instances, indexed by `GearId`
  - `connections` — adjacency list; each `GearId` maps to the list of
    `GearId`s whose pitch circles touch it
  - `rigidAxles` — adjacency list for gears that share a physical axle
    (co-axial, zero radial offset). These rotate together 1:1 in the same
    direction, regardless of tooth count.

-}
type alias GearGraph =
    { instances : Array GearInstance
    , connections : Dict GearId (List GearId)
    , rigidAxles : Dict GearId (List GearId)
    }
