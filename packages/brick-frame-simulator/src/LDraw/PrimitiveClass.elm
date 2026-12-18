module LDraw.PrimitiveClass exposing (Primitive, PrimitiveKind(..), primitives)

{-| The LDraw connection primitives (and the auxiliary pieces drawn with them)
that brick-catalog's curated parts use, classified like the review tool
`scripts/generate-part-geometry-facts.mjs` does (its PRIMITIVES table), with
each primitive's own local Y extent. `LDraw.Connectivity`'s fallback
extraction reads it for parts without a table entry; its name rules cover
primitives not listed here and are checked against this list.

Generated from brick-catalog 4891685 (2026-12-17) dist/bundles.
Do not edit by hand: run `make part-geometry-facts`.

-}

import Dict exposing (Dict)


{-| What a primitive is. Axle profiles split as the review tool decides a run
of them: `AxleBody` (axlehol8, axleho10) and `AxleEnd` mark an axle,
`AxleFiller` (axleho12) is neither, other `AxleProfile` pieces take the
class of their run. `Auxiliary` pieces are drawn with connectors (friction
ribs, collars, bushes) but are none themselves.
-}
type PrimitiveKind
    = Stud
    | AntiStud
    | PinHole
    | AxleProfile
    | AxleBody
    | AxleFiller
    | AxleEnd
    | PinMale
    | PinMaleFriction
    | WheelPin
    | Clip
    | ClickHinge
    | HingeFinger
    | Ball
    | BallSocket
    | GearTooth
    | Auxiliary


{-| A primitive's kind and the Y extent of its own geometry (its local axis:
studs and tubes stand on it, holes, axles and pins run along it).
-}
type alias Primitive =
    { kind : PrimitiveKind
    , minY : Float
    , maxY : Float
    }


{-| 132 primitives by base file name (no `48/` or `8/` prefix).
-}
primitives : Dict String Primitive
primitives =
    Dict.fromList
        [ ( "1-4stud4.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "1-8stud4.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "2-4stud4.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "3-16stud4.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "axl2ho10.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl2hol2.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl2hol3.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl2hol8.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "axl2hol9.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl2hole.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "axl3ho10.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl3hol2.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl3hol3.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl3hol8.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "axl3hol9.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl3hole.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "axl4hol2.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl4hol3.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl4hole.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "axl5ho10.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl5hol8.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axl5hol9.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axleend.dat", { kind = AxleEnd, minY = 0, maxY = 0 } )
        , ( "axleend2.dat", { kind = AxleEnd, minY = 0.5, maxY = 2.5 } )
        , ( "axleend20.dat", { kind = AxleEnd, minY = -19.5, maxY = 0 } )
        , ( "axleho10.dat", { kind = AxleBody, minY = 0, maxY = 0 } )
        , ( "axleho12.dat", { kind = AxleFiller, minY = 0, maxY = 1 } )
        , ( "axlehol2.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axlehol3.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axlehol4.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "axlehol5.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "axlehol6.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "axlehol8.dat", { kind = AxleBody, minY = 0, maxY = 1 } )
        , ( "axlehol9.dat", { kind = AxleProfile, minY = 0, maxY = 0 } )
        , ( "axlehole.dat", { kind = AxleProfile, minY = 0, maxY = 1 } )
        , ( "beamhol2.dat", { kind = PinHole, minY = -5, maxY = 5 } )
        , ( "beamhole.dat", { kind = PinHole, minY = -10, maxY = 10 } )
        , ( "boxjcyl4.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "bush.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "bush0.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "bush0a.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "bush1.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "bushlock.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "clh-base.dat", { kind = ClickHinge, minY = 0, maxY = 0 } )
        , ( "clh-finger.dat", { kind = ClickHinge, minY = 0, maxY = 0 } )
        , ( "clh4.dat", { kind = ClickHinge, minY = -6, maxY = 6 } )
        , ( "clh6.dat", { kind = ClickHinge, minY = -7.45, maxY = 6 } )
        , ( "clh6c.dat", { kind = ClickHinge, minY = 0, maxY = 0 } )
        , ( "clh6d.dat", { kind = ClickHinge, minY = -7.45, maxY = 6 } )
        , ( "clh6u.dat", { kind = ClickHinge, minY = -7.45, maxY = 6 } )
        , ( "clip1.dat", { kind = Clip, minY = -4, maxY = 4 } )
        , ( "clip2.dat", { kind = Clip, minY = -4, maxY = 4 } )
        , ( "clip4.dat", { kind = Clip, minY = -4, maxY = 4 } )
        , ( "clip6.dat", { kind = Clip, minY = -8.52, maxY = 12.2 } )
        , ( "confric.dat", { kind = PinMaleFriction, minY = -20, maxY = 0 } )
        , ( "confric10.dat", { kind = PinMaleFriction, minY = -20, maxY = 0 } )
        , ( "confric3.dat", { kind = PinMaleFriction, minY = -40, maxY = 0 } )
        , ( "confric4.dat", { kind = PinMaleFriction, minY = -20, maxY = 0 } )
        , ( "confric5.dat", { kind = PinMaleFriction, minY = -20, maxY = 0 } )
        , ( "confric6.dat", { kind = PinMaleFriction, minY = -20, maxY = 0 } )
        , ( "confric8.dat", { kind = PinMaleFriction, minY = -20, maxY = 0 } )
        , ( "confric9.dat", { kind = PinMaleFriction, minY = -20, maxY = 0 } )
        , ( "confricrib1.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "confricrib2.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "confricrib3.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "confricrib4.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "connect.dat", { kind = PinMale, minY = -20, maxY = 0 } )
        , ( "connect2.dat", { kind = PinMale, minY = -20, maxY = 0 } )
        , ( "connect8.dat", { kind = PinMale, minY = -20, maxY = 0 } )
        , ( "connectcollar1.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "connectcollar4.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "connectring.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "connectslit2.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "connectslit4.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "connhol3.dat", { kind = PinHole, minY = -10, maxY = 8 } )
        , ( "connhole.dat", { kind = PinHole, minY = -10, maxY = 10 } )
        , ( "cylj4x8.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "empty.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "fric.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "h1.dat", { kind = HingeFinger, minY = 0, maxY = 14 } )
        , ( "h2.dat", { kind = HingeFinger, minY = 0, maxY = 14 } )
        , ( "joint8ball.dat", { kind = Ball, minY = -8, maxY = 8 } )
        , ( "joint8socket1.dat", { kind = BallSocket, minY = -7.75, maxY = 7.75 } )
        , ( "joint8socket3.dat", { kind = BallSocket, minY = 0, maxY = 0 } )
        , ( "npeghol2.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "npeghol3a.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "npeghol4.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "npeghol4a.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "npeghol6c.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "npeghol7.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "npeghol7a.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "npeghole.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "peghole.dat", { kind = PinHole, minY = 0, maxY = 2 } )
        , ( "ridgea.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "ridges.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "st4jfil4.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "steerend.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "stud.dat", { kind = Stud, minY = -4, maxY = 0 } )
        , ( "stud10.dat", { kind = Stud, minY = -4, maxY = 0 } )
        , ( "stud18a.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "stud2.dat", { kind = Stud, minY = -4, maxY = 0 } )
        , ( "stud23d.dat", { kind = AntiStud, minY = 0, maxY = 4 } )
        , ( "stud2a.dat", { kind = Stud, minY = -4, maxY = 0 } )
        , ( "stud2s.dat", { kind = AntiStud, minY = 0, maxY = 2 } )
        , ( "stud2s2.dat", { kind = AntiStud, minY = 0, maxY = 2 } )
        , ( "stud2s2e.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "stud3.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "stud3a.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "stud4.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "stud4a.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "stud4f2w.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "stud4o.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "stud4od.dat", { kind = AntiStud, minY = -4, maxY = 0 } )
        , ( "stud4s.dat", { kind = AntiStud, minY = -2, maxY = 0 } )
        , ( "stud6a.dat", { kind = Stud, minY = -4, maxY = 0 } )
        , ( "stud7.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "stud8.dat", { kind = Auxiliary, minY = 0, maxY = 0 } )
        , ( "studa.dat", { kind = Stud, minY = -4, maxY = 0 } )
        , ( "tooth16.dat", { kind = GearTooth, minY = -0.13, maxY = 4.6 } )
        , ( "tooth24.dat", { kind = GearTooth, minY = -0.15, maxY = 5.35 } )
        , ( "tooth24a.dat", { kind = GearTooth, minY = -6.72, maxY = 0 } )
        , ( "tooth24b.dat", { kind = GearTooth, minY = -6.72, maxY = 1.89 } )
        , ( "tooth40.dat", { kind = GearTooth, minY = -0.15, maxY = 5.35 } )
        , ( "tooth8.dat", { kind = GearTooth, minY = 0.23, maxY = 5.43 } )
        , ( "tooth8a.dat", { kind = GearTooth, minY = 0.23, maxY = 5.43 } )
        , ( "toothb12.dat", { kind = GearTooth, minY = -0.09, maxY = 7 } )
        , ( "toothb14.dat", { kind = GearTooth, minY = -18, maxY = -9.66 } )
        , ( "toothb20.dat", { kind = GearTooth, minY = -6.13, maxY = 0.48 } )
        , ( "wpin.dat", { kind = WheelPin, minY = -12, maxY = 0 } )
        , ( "wpin2.dat", { kind = WheelPin, minY = -12, maxY = 2 } )
        , ( "wpin2a.dat", { kind = WheelPin, minY = -12, maxY = 2 } )
        , ( "wpinhol2.dat", { kind = PinHole, minY = -1, maxY = 0 } )
        ]
