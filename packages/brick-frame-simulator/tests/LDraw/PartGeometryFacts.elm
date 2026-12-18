module LDraw.PartGeometryFacts exposing (Connector, ConnectorKind(..), GearTeeth, PartFacts, PartialTube, Triple, facts)

{-| Connection facts measured from the real LDraw geometry of every curated part
(visible and hidden), for CuratedGeometryTest. Positions are LDraw units in part
space with LDraw's Y-down axes, as in Connectivity.elm: a top stud sits at its
base with axis ( 0, -1, 0 ), an anti-stud at its open end with axis ( 0, 1, 0 ).
Holes, axles and pins are segments: `position` is the middle, `axis` the
direction (sign-free), `length` the extent. `bbox` covers all geometry,
`bodyBox` all but the studs' own geometry.

Generated from brick-catalog 4891685 (2026-12-17) dist/bundles.
Do not edit by hand: run `make part-geometry-facts`.

-}

import Dict exposing (Dict)


{-| A point or direction ( x, y, z ).
-}
type alias Triple =
    ( Float, Float, Float )


{-| What a connection primitive is. `BarCandidate` is a plain 4 LDU radius
cylinder, which may or may not be a bar. `HollowStudBore` is the 4 LDU bore
of a hollow stud, reported but not judged.
-}
type ConnectorKind
    = Stud
    | AntiStud
    | PinHole
    | AxleHole
    | AxleMale
    | PinMale
    | PinMaleFriction
    | WheelPin
    | Clip
    | ClickHinge
    | HingeFinger
    | Ball
    | BallSocket
    | BarCandidate
    | HollowStudBore


{-| One connector found in a part's geometry.
-}
type alias Connector =
    { kind : ConnectorKind
    , position : Triple
    , axis : Triple
    , length : Float
    , primitive : String
    }


{-| How many gear teeth of one tooth primitive a part has.
-}
type alias GearTeeth =
    { primitive : String
    , count : Int
    }


{-| The facts for one curated part.
-}
type alias PartFacts =
    { file : String
    , hidden : Bool
    , movedTo : Maybe String
    , category : String
    , bbox : { min : Triple, max : Triple }
    , bodyBox : { min : Triple, max : Triple }
    , connectors : List Connector
    , gearTeeth : List GearTeeth
    , partialTubes : List PartialTube
    , unresolved : List String
    }


{-| A partial (fractional) tube wall at an anti-stud spot, with the neighbour
cells it faces as unit steps ( dx, dz ) (times 10 LDU); a whole tube faces all
eight and is not listed.
-}
type alias PartialTube =
    { position : Triple
    , faces : List ( Int, Int )
    }


{-| 317 curated parts by file name.
-}
facts : Dict String PartFacts
facts =
    Dict.fromList
        [ ( "3005.dat"
          , { file = "3005.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3004.dat"
          , { file = "3004.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3622.dat"
          , { file = "3622.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -30, -4, -10 ), max = ( 30, 24, 10 ) }
            , bodyBox = { min = ( -30, 0, -10 ), max = ( 30, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 10, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3010.dat"
          , { file = "3010.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -40, -4, -10 ), max = ( 40, 24, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3009.dat"
          , { file = "3009.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -60, -4, -10 ), max = ( 60, 24, 10 ) }
            , bodyBox = { min = ( -60, 0, -10 ), max = ( 60, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3008.dat"
          , { file = "3008.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -80, -4, -10 ), max = ( 80, 24, 10 ) }
            , bodyBox = { min = ( -80, 0, -10 ), max = ( 80, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3003.dat"
          , { file = "3003.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 24, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 24, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3002.dat"
          , { file = "3002.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -30, -4, -20 ), max = ( 30, 24, 20 ) }
            , bodyBox = { min = ( -30, 0, -20 ), max = ( 30, 24, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 10, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -20, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -20, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3001.dat"
          , { file = "3001.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -40, -4, -20 ), max = ( 40, 24, 20 ) }
            , bodyBox = { min = ( -40, 0, -20 ), max = ( 40, 24, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3007.dat"
          , { file = "3007.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -80, -4, -20 ), max = ( 80, 24, 20 ) }
            , bodyBox = { min = ( -80, 0, -20 ), max = ( 80, 24, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3024.dat"
          , { file = "3024.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3023.dat"
          , { file = "3023.dat"
            , hidden = True
            , movedTo = Just "3023b.dat"
            , category = "Plate"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3023b.dat"
          , { file = "3023b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3710.dat"
          , { file = "3710.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -40, -4, -10 ), max = ( 40, 8, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3666.dat"
          , { file = "3666.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -60, -4, -10 ), max = ( 60, 8, 10 ) }
            , bodyBox = { min = ( -60, 0, -10 ), max = ( 60, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3460.dat"
          , { file = "3460.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -80, -4, -10 ), max = ( 80, 8, 10 ) }
            , bodyBox = { min = ( -80, 0, -10 ), max = ( 80, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3022.dat"
          , { file = "3022.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3021.dat"
          , { file = "3021.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -30, -4, -20 ), max = ( 30, 8, 20 ) }
            , bodyBox = { min = ( -30, 0, -20 ), max = ( 30, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -20, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -20, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3020.dat"
          , { file = "3020.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -40, -4, -20 ), max = ( 40, 8, 20 ) }
            , bodyBox = { min = ( -40, 0, -20 ), max = ( 40, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3795.dat"
          , { file = "3795.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -60, -4, -20 ), max = ( 60, 8, 20 ) }
            , bodyBox = { min = ( -60, 0, -20 ), max = ( 60, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3034.dat"
          , { file = "3034.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -80, -4, -20 ), max = ( 80, 8, 20 ) }
            , bodyBox = { min = ( -80, 0, -20 ), max = ( 80, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3031.dat"
          , { file = "3031.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -40, -4, -40 ), max = ( 40, 8, 40 ) }
            , bodyBox = { min = ( -40, 0, -40 ), max = ( 40, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3040.dat"
          , { file = "3040.dat"
            , hidden = True
            , movedTo = Just "3040b.dat"
            , category = "Slope"
            , bbox = { min = ( -10, -4, -30 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3040b.dat"
          , { file = "3040b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -30 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3039.dat"
          , { file = "3039.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -20, -4, -30 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -30 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3038.dat"
          , { file = "3038.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -30, -4, -30 ), max = ( 30, 24, 10 ) }
            , bodyBox = { min = ( -30, 0, -30 ), max = ( 30, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 10, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( -20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3037.dat"
          , { file = "3037.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -40, -4, -30 ), max = ( 40, 24, 10 ) }
            , bodyBox = { min = ( -40, 0, -30 ), max = ( 40, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 0, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 20, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3298.dat"
          , { file = "3298.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -20, -4, -50 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -50 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 10, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud4s.dat" }
                , { kind = AntiStud, position = ( 0, 24, -30 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 0, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "54200.dat"
          , { file = "54200.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -15.6, -10 ), max = ( 10, 0, 10 ) }
            , bodyBox = { min = ( -10, -15.6, -10 ), max = ( 10, 0, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3070.dat"
          , { file = "3070.dat"
            , hidden = True
            , movedTo = Just "3070a.dat"
            , category = "Tile"
            , bbox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3070b.dat"
          , { file = "3070b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3069.dat"
          , { file = "3069.dat"
            , hidden = True
            , movedTo = Just "3069b.dat"
            , category = "Tile"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3069b.dat"
          , { file = "3069b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3068.dat"
          , { file = "3068.dat"
            , hidden = True
            , movedTo = Just "3068b.dat"
            , category = "Tile"
            , bbox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3068b.dat"
          , { file = "3068b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2431.dat"
          , { file = "2431.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -40, 0, -10 ), max = ( 40, 8, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6636.dat"
          , { file = "6636.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -60, 0, -10 ), max = ( 60, 8, 10 ) }
            , bodyBox = { min = ( -60, 0, -10 ), max = ( 60, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "87087.dat"
          , { file = "87087.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -10, -4, -14 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4070.dat"
          , { file = "4070.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 10, -6 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "26604.dat"
          , { file = "26604.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -10, -4, -14 ), max = ( 14, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 10, 10, 0 ), axis = ( 1, 0, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4733.dat"
          , { file = "4733.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -14, -4, -14 ), max = ( 14, 24, 14 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -10, 10, 0 ), axis = ( -1, 0, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 10, 10 ), axis = ( 0, 0, 1 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 10, 10, 0 ), axis = ( 1, 0, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "11211.dat"
          , { file = "11211.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -20, -4, -14 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 10, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "30414.dat"
          , { file = "30414.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -40, -4, -14 ), max = ( 40, 24, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -10, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 10, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 30, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32952.dat"
          , { file = "32952.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -10, -4, -14 ), max = ( 10, 40, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 40, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 0, 30, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "22885.dat"
          , { file = "22885.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -20, -4, -14 ), max = ( 20, 40, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 40, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 10, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 30, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 30, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "36840.dat"
          , { file = "36840.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -10, -12, -18 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, -12, -14 ), max = ( 10, 8, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( 0, -2, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "36841.dat"
          , { file = "36841.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -10, -4, -18 ), max = ( 10, 20, 10 ) }
            , bodyBox = { min = ( -10, 0, -14 ), max = ( 10, 20, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 10, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "99781.dat"
          , { file = "99781.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -20, -4, -18 ), max = ( 20, 20, 10 ) }
            , bodyBox = { min = ( -20, 0, -14 ), max = ( 20, 20, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 10, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 10, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "99780.dat"
          , { file = "99780.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -20, -12, -18 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, -12, -14 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, -2, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, -2, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "99207.dat"
          , { file = "99207.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -20, -32, -18 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, -32, -14 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, -22, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, -22, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, -2, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, -2, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44728.dat"
          , { file = "44728.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -20, -4, -18 ), max = ( 20, 40, 10 ) }
            , bodyBox = { min = ( -20, 0, -14 ), max = ( 20, 40, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 10, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 10, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 30, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 30, -14 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "99206.dat"
          , { file = "99206.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bracket"
            , bbox = { min = ( -20, -4, -14 ), max = ( 20, 16, 30 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 16, 30 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 16, 10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 6, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 6, -10 ), axis = ( 0, 0, -1 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 8, 20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 8, 20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3647.dat"
          , { file = "3647.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -12.43, -12.43, -10 ), max = ( 12.43, 12.43, 10 ) }
            , bodyBox = { min = ( -12.43, -12.43, -10 ), max = ( 12.43, 12.43, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol2.dat axlehole.dat" } ]
            , gearTeeth = [ { primitive = "tooth8.dat", count = 8 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4019.dat"
          , { file = "4019.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -21.64, -21.64, -10 ), max = ( 21.64, 21.64, 10 ) }
            , bodyBox = { min = ( -21.64, -21.64, -10 ), max = ( 21.64, 21.64, 10 ) }
            , connectors =
                [ { kind = AxleHole, position = ( -0.2, -0.2, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol6.dat" }
                , { kind = AxleHole, position = ( 0.2, 0.2, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol6.dat" }
                ]
            , gearTeeth = [ { primitive = "tooth16.dat", count = 16 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3648.dat"
          , { file = "3648.dat"
            , hidden = True
            , movedTo = Just "3648b.dat"
            , category = "Technic"
            , bbox = { min = ( -32.39, -32.39, -9.62 ), max = ( 32.39, 32.39, 9.63 ) }
            , bodyBox = { min = ( -32.39, -32.39, -9.62 ), max = ( 32.39, 32.39, 9.63 ) }
            , connectors = []
            , gearTeeth = [ { primitive = "tooth24.dat", count = 24 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3649.dat"
          , { file = "3649.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -52.35, -52.35, -10 ), max = ( 52.35, 52.35, 10 ) }
            , bodyBox = { min = ( -52.35, -52.35, -10 ), max = ( 52.35, 52.35, 10 ) }
            , connectors =
                [ { kind = AxleHole, position = ( 0, -20, 0 ), axis = ( 0, 0, 1 ), length = 15.6, primitive = "axlehol5.dat" }
                , { kind = AxleHole, position = ( -20, 0, 0 ), axis = ( 0, 0, 1 ), length = 15.6, primitive = "axlehol5.dat" }
                , { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" }
                , { kind = AxleHole, position = ( 20, 0, 0 ), axis = ( 0, 0, 1 ), length = 15.6, primitive = "axlehol5.dat" }
                , { kind = AxleHole, position = ( 0, 20, 0 ), axis = ( 0, 0, 1 ), length = 15.6, primitive = "axlehol5.dat" }
                ]
            , gearTeeth = [ { primitive = "tooth40.dat", count = 40 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32316.dat"
          , { file = "32316.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -49 ), max = ( 9, 10, 49 ) }
            , bodyBox = { min = ( -9, -10, -49 ), max = ( 9, 10, 49 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, -40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32524.dat"
          , { file = "32524.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -69 ), max = ( 9, 10, 69 ) }
            , bodyBox = { min = ( -9, -10, -69 ), max = ( 9, 10, 69 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, -60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "peghole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "40490.dat"
          , { file = "40490.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -89 ), max = ( 9, 10, 89 ) }
            , bodyBox = { min = ( -9, -10, -89 ), max = ( 9, 10, 89 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, -80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, 0, -60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3704.dat"
          , { file = "3704.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -19.5, -6, -6 ), max = ( 19.5, 6, 6 ) }
            , bodyBox = { min = ( -19.5, -6, -6 ), max = ( 19.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 39, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3705.dat"
          , { file = "3705.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -39.5, -6, -6 ), max = ( 39.5, 6, 6 ) }
            , bodyBox = { min = ( -39.5, -6, -6 ), max = ( 39.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 79, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3706.dat"
          , { file = "3706.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -59.5, -6, -6 ), max = ( 59.5, 6, 6 ) }
            , bodyBox = { min = ( -59.5, -6, -6 ), max = ( 59.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 119, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3707.dat"
          , { file = "3707.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -79.5, -6, -6 ), max = ( 79.5, 6, 6 ) }
            , bodyBox = { min = ( -79.5, -6, -6 ), max = ( 79.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 159, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6590.dat"
          , { file = "6590.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -9, -10 ), max = ( 9, 9, 10 ) }
            , bodyBox = { min = ( -9, -9, -10 ), max = ( 9, 9, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2780.dat"
          , { file = "2780.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -7.8, -8 ), max = ( 20, 7.8, 8 ) }
            , bodyBox = { min = ( -20, -7.8, -8 ), max = ( 20, 7.8, 8 ) }
            , connectors =
                [ { kind = PinMaleFriction, position = ( -10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric5.dat" }
                , { kind = PinMaleFriction, position = ( 10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric5.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3673.dat"
          , { file = "3673.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -8, -8 ), max = ( 20, 8, 8 ) }
            , bodyBox = { min = ( -20, -8, -8 ), max = ( 20, 8, 8 ) }
            , connectors =
                [ { kind = PinMale, position = ( -10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect.dat" }
                , { kind = PinMale, position = ( 10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6558.dat"
          , { file = "6558.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -30, -7.8, -8 ), max = ( 30, 7.8, 8 ) }
            , bodyBox = { min = ( -30, -7.8, -8 ), max = ( 30, 7.8, 8 ) }
            , connectors =
                [ { kind = PinMaleFriction, position = ( -20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric5.dat" }
                , { kind = PinMaleFriction, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric8.dat" }
                , { kind = PinMaleFriction, position = ( 20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric6.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "43093.dat"
          , { file = "43093.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -8, -8 ), max = ( 19.5, 8, 8 ) }
            , bodyBox = { min = ( -20, -8, -8 ), max = ( 19.5, 8, 8 ) }
            , connectors =
                [ { kind = AxleMale, position = ( 9.75, 0, 0 ), axis = ( 1, 0, 0 ), length = 19.5, primitive = "axleend20.dat" }
                , { kind = PinMaleFriction, position = ( -10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric4.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4274.dat"
          , { file = "4274.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -8, -8 ), max = ( 4, 8, 8 ) }
            , bodyBox = { min = ( -20, -8, -8 ), max = ( 0, 8, 8 ) }
            , connectors =
                [ { kind = PinMale, position = ( -10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "10928.dat"
          , { file = "10928.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -12.43, -12.43, -10 ), max = ( 12.43, 12.43, 10 ) }
            , bodyBox = { min = ( -12.43, -12.43, -10 ), max = ( 12.43, 12.43, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol2.dat axlehole.dat" } ]
            , gearTeeth = [ { primitive = "tooth8a.dat", count = 8 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "11214.dat"
          , { file = "11214.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -30, -8, -8 ), max = ( 29.5, 8, 8 ) }
            , bodyBox = { min = ( -30, -8, -8 ), max = ( 29.5, 8, 8 ) }
            , connectors =
                [ { kind = AxleMale, position = ( 19.75, 0, 0 ), axis = ( 1, 0, 0 ), length = 19.5, primitive = "axleend20.dat" }
                , { kind = PinMaleFriction, position = ( -10, 0, 0 ), axis = ( 1, 0, 0 ), length = 40, primitive = "confric3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "11955.dat"
          , { file = "11955.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -12.43, -12.43, -10 ), max = ( 12.43, 12.43, 10 ) }
            , bodyBox = { min = ( -12.43, -12.43, -10 ), max = ( 12.43, 12.43, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axl4hol2.dat axl4hole.dat" } ]
            , gearTeeth = [ { primitive = "tooth8a.dat", count = 8 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "125c01.dat"
          , { file = "125c01.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Boat"
            , bbox = { min = ( -68, -4, -341.32 ), max = ( 68, 89.32, 220 ) }
            , bodyBox = { min = ( -68, 0, -341.32 ), max = ( 68, 89.32, 220 ) }
            , connectors =
                [ { kind = Stud, position = ( -50, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 10, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 30, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 24, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 24, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 24, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 24, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 64, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 64, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 64, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 64, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "14417.dat"
          , { file = "14417.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -28 ), max = ( 20, 12, 10 ) }
            , bodyBox = { min = ( -20, -4, -28 ), max = ( 20, 12, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Ball, position = ( 0, 4, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "joint8ball.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "14418.dat"
          , { file = "14418.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -20, -4, -10 ), max = ( 35, 11.75, 10 ) }
            , bodyBox = { min = ( -20, -3.75, -10 ), max = ( 35, 11.75, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = BallSocket, position = ( 30, 4, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "joint8socket1.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "15100.dat"
          , { file = "15100.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -9 ), max = ( 30, 10, 9 ) }
            , bodyBox = { min = ( -9, -10, -9 ), max = ( 30, 10, 9 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinMaleFriction, position = ( 20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric10.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "15459.dat"
          , { file = "15459.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -10, -9, -90 ), max = ( 10, 9, 9 ) }
            , bodyBox = { min = ( -10, -9, -90 ), max = ( 10, 9, 9 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, -60 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -40 ), axis = ( 1, 0, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -20 ), axis = ( 1, 0, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "beamhole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "1846.dat"
          , { file = "1846.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Car"
            , bbox = { min = ( -40, -4, -50 ), max = ( 40, 40, 10 ) }
            , bodyBox = { min = ( -40, 0, -50 ), max = ( 40, 40, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 32, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 24, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 24, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "18654.dat"
          , { file = "18654.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -9 ), max = ( 9, 10, 9 ) }
            , bodyBox = { min = ( -9, -10, -9 ), max = ( 9, 10, 9 ) }
            , connectors = [ { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "18938.dat"
          , { file = "18938.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -76.75, -30, -76.75 ), max = ( 76.75, 10, 76.75 ) }
            , bodyBox = { min = ( -76.75, -30, -76.75 ), max = ( 76.75, 10, 76.75 ) }
            , connectors =
                [ { kind = PinHole, position = ( -40, -20, -20 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connhol3.dat" }
                , { kind = PinHole, position = ( -40, -20, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connhol3.dat" }
                , { kind = PinHole, position = ( -40, -20, 20 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connhol3.dat" }
                , { kind = PinHole, position = ( 40, -20, -20 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connhol3.dat" }
                , { kind = PinHole, position = ( 40, -20, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connhol3.dat" }
                , { kind = PinHole, position = ( 40, -20, 20 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connhol3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2335.dat"
          , { file = "2335.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Flag"
            , bbox = { min = ( -6.56, 0, -4.05 ), max = ( 6.56, 40, 50 ) }
            , bodyBox = { min = ( -6.56, 0, -4.05 ), max = ( 6.56, 40, 50 ) }
            , connectors =
                [ { kind = Clip, position = ( 0, 4, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clip1.dat" }
                , { kind = Clip, position = ( 0, 36, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clip1.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2352.dat"
          , { file = "2352.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Windscreen"
            , bbox = { min = ( -40, -4, -30 ), max = ( 40, 72, 10 ) }
            , bodyBox = { min = ( -40, 0, -30 ), max = ( 40, 72, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 72, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 72, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 72, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2429.dat"
          , { file = "2429.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -40, -4, -8 ), max = ( 8, 8, 20 ) }
            , bodyBox = { min = ( -40, 0, -8 ), max = ( 8, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, 10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2430.dat"
          , { file = "2430.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -8, -4, -8 ), max = ( 40, 8, 20 ) }
            , bodyBox = { min = ( -8, 0, -8 ), max = ( 40, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 20, 8, 10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = PinMale, position = ( 0, 6, 0 ), axis = ( 0, 1, 0 ), length = 4, primitive = "connect2.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2489.dat"
          , { file = "2489.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Container"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 40, 20 ) }
            , bodyBox = { min = ( -20, -4, -20 ), max = ( 20, 40, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 40, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AxleHole, position = ( 0, 34, 0 ), axis = ( 0, 1, 0 ), length = 4, primitive = "axlehol2.dat axlehol3.dat axlehole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2736.dat"
          , { file = "2736.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -8, -8 ), max = ( 17, 8, 8 ) }
            , bodyBox = { min = ( -20, -8, -8 ), max = ( 17, 8, 8 ) }
            , connectors = [ { kind = AxleMale, position = ( 8.5, 0, 0 ), axis = ( 1, 0, 0 ), length = 17, primitive = "axleend2.dat axlehol2.dat axlehol8.dat axlehol9.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3001b.dat"
          , { file = "3001b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -40, -4, -20 ), max = ( 40, 24, 20 ) }
            , bodyBox = { min = ( -40, 0, -20 ), max = ( 40, 24, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3006.dat"
          , { file = "3006.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -100, -4, -20 ), max = ( 100, 24, 20 ) }
            , bodyBox = { min = ( -100, 0, -20 ), max = ( 100, 24, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -80, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3011.dat"
          , { file = "3011.dat"
            , hidden = True
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -80, -11, -40 ), max = ( 80, 48, 40 ) }
            , bodyBox = { min = ( -80, -11, -40 ), max = ( 80, 48, 40 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3023bp00.dat"
          , { file = "3023bp00.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "30258.dat"
          , { file = "30258.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Roadsign"
            , bbox = { min = ( -20, -20, -9 ), max = ( 20, 20, 3.95 ) }
            , bodyBox = { min = ( -20, -20, -9 ), max = ( 20, 20, 3.95 ) }
            , connectors = [ { kind = Clip, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clip4.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "30374.dat"
          , { file = "30374.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bar"
            , bbox = { min = ( -4, 0, -4 ), max = ( 4, 80, 4 ) }
            , bodyBox = { min = ( -4, 0, -4 ), max = ( 4, 80, 4 ) }
            , connectors = [ { kind = BarCandidate, position = ( 0, 40, 0 ), axis = ( 0, 1, 0 ), length = 80, primitive = "cyli r4" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3040a.dat"
          , { file = "3040a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -30 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 10, 24, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3062.dat"
          , { file = "3062.dat"
            , hidden = True
            , movedTo = Just "3062b.dat"
            , category = "Technic"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4od.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3062a.dat"
          , { file = "3062a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3062b.dat"
          , { file = "3062b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4od.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3068a.dat"
          , { file = "3068a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3069a.dat"
          , { file = "3069a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3069bp64.dat"
          , { file = "3069bp64.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3070a.dat"
          , { file = "3070a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32009.dat"
          , { file = "32009.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -169 ), max = ( 89, 10, 9 ) }
            , bodyBox = { min = ( -9, -10, -169 ), max = ( 89, 10, 9 ) }
            , connectors =
                [ { kind = AxleHole, position = ( 0, 0, -160 ), axis = ( 0, 1, 0 ), length = 20, primitive = "axlehol4.dat" }
                , { kind = AxleHole, position = ( 80, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "axlehol4.dat" }
                , { kind = PinHole, position = ( 0, 0, -140 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -120 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -100 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinHole, position = ( 40, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinHole, position = ( 60, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32054.dat"
          , { file = "32054.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -30, -9, -9 ), max = ( 30, 9, 9 ) }
            , bodyBox = { min = ( -30, -9, -9 ), max = ( 30, 9, 9 ) }
            , connectors =
                [ { kind = AxleHole, position = ( -20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "axlehol5.dat" }
                , { kind = PinMaleFriction, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric9.dat" }
                , { kind = PinMaleFriction, position = ( 20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric6.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32062.dat"
          , { file = "32062.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -19.5, -6, -6 ), max = ( 19.5, 6, 6 ) }
            , bodyBox = { min = ( -19.5, -6, -6 ), max = ( 19.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 39, primitive = "axleend2.dat axlehol2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32073.dat"
          , { file = "32073.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -49.5, -6, -6 ), max = ( 49.5, 6, 6 ) }
            , bodyBox = { min = ( -49.5, -6, -6 ), max = ( 49.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 99, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32123a.dat"
          , { file = "32123a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -9, -5 ), max = ( 9, 9, 5 ) }
            , bodyBox = { min = ( -9, -9, -5 ), max = ( 9, 9, 5 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 10, primitive = "axl2hole.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32198.dat"
          , { file = "32198.dat"
            , hidden = True
            , movedTo = Just "32198a.dat"
            , category = "Technic"
            , bbox = { min = ( -26, -26, -7 ), max = ( 26, 26, 3 ) }
            , bodyBox = { min = ( -26, -26, -7 ), max = ( 26, 26, 3 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, -3.5 ), axis = ( 0, 0, 1 ), length = 7, primitive = "axlehol5.dat" } ]
            , gearTeeth = [ { primitive = "toothb20.dat", count = 20 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32198a.dat"
          , { file = "32198a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -26, -26, -7 ), max = ( 26, 26, 3 ) }
            , bodyBox = { min = ( -26, -26, -7 ), max = ( 26, 26, 3 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, -3.5 ), axis = ( 0, 0, 1 ), length = 7, primitive = "axlehol5.dat" } ]
            , gearTeeth = [ { primitive = "toothb20.dat", count = 20 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32209.dat"
          , { file = "32209.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -55, -8, -8 ), max = ( 52.5, 8, 8 ) }
            , bodyBox = { min = ( -55, -8, -8 ), max = ( 52.5, 8, 8 ) }
            , connectors = [ { kind = AxleMale, position = ( -1.25, 0, 0 ), axis = ( 1, 0, 0 ), length = 107.5, primitive = "axleend.dat axleend2.dat axleho10.dat axleho12.dat axlehol2.dat axlehol3.dat axlehol8.dat axlehol9.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32235.dat"
          , { file = "32235.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -190, -6, -6 ), max = ( 190, 6, 6 ) }
            , bodyBox = { min = ( -190, -6, -6 ), max = ( 190, 6, 6 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -190, 0, 0 ), axis = ( -1, 0, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 190, 0, 0 ), axis = ( 1, 0, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 332.8, primitive = "axleho10.dat axlehol3.dat axlehol8.dat axlehol9.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32269.dat"
          , { file = "32269.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -27, -27, -10 ), max = ( 27, 27, 10 ) }
            , bodyBox = { min = ( -27, -27, -10 ), max = ( 27, 27, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol6.dat" } ]
            , gearTeeth = [ { primitive = "toothb12.dat", count = 20 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32270.dat"
          , { file = "32270.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -17, -17, -10 ), max = ( 17, 17, 10 ) }
            , bodyBox = { min = ( -17, -17, -10 ), max = ( 17, 17, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axl2hole.dat" } ]
            , gearTeeth = [ { primitive = "toothb12.dat", count = 12 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32278.dat"
          , { file = "32278.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -149 ), max = ( 9, 10, 149 ) }
            , bodyBox = { min = ( -9, -10, -149 ), max = ( 9, 10, 149 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, -140 ), axis = ( 0, 1, 0 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, 0, -120 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -100 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 100 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 120 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 140 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32449.dat"
          , { file = "32449.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -5, -39 ), max = ( 9, 5, 39 ) }
            , bodyBox = { min = ( -9, -5, -39 ), max = ( 9, 5, 39 ) }
            , connectors =
                [ { kind = AxleHole, position = ( 0, 0, -30 ), axis = ( 0, 1, 0 ), length = 10, primitive = "axlehol4.dat" }
                , { kind = AxleHole, position = ( 0, 0, 30 ), axis = ( 0, 1, 0 ), length = 10, primitive = "axlehol4.dat" }
                , { kind = PinHole, position = ( 0, 0, -10 ), axis = ( 0, 1, 0 ), length = 10, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, 0, 10 ), axis = ( 0, 1, 0 ), length = 10, primitive = "beamhol2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3245c.dat"
          , { file = "3245c.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 48, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 48, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32523.dat"
          , { file = "32523.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -29 ), max = ( 9, 10, 29 ) }
            , bodyBox = { min = ( -9, -10, -29 ), max = ( 9, 10, 29 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, -20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32525.dat"
          , { file = "32525.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -109 ), max = ( 9, 10, 109 ) }
            , bodyBox = { min = ( -9, -10, -109 ), max = ( 9, 10, 109 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, -100 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, -20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 100 ), axis = ( 0, 1, 0 ), length = 20, primitive = "peghole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32526.dat"
          , { file = "32526.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -10, -9 ), max = ( 49, 10, 89 ) }
            , bodyBox = { min = ( -9, -10, -9 ), max = ( 49, 10, 89 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 40 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 60 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinHole, position = ( 0, 0, 80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinHole, position = ( 20, 0, 80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinHole, position = ( 40, 0, 80 ), axis = ( 0, 1, 0 ), length = 20, primitive = "beamhole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32527.dat"
          , { file = "32527.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -36.52, -58.97, -20 ), max = ( 9, -4, 79.69 ) }
            , bodyBox = { min = ( -36.52, -58.97, -20 ), max = ( 9, -4, 79.69 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, -50, -10 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, -30, -10 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32528.dat"
          , { file = "32528.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -58.97, -20 ), max = ( 36.52, -4, 79.69 ) }
            , bodyBox = { min = ( -9, -58.97, -20 ), max = ( 36.52, -4, 79.69 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, -50, -10 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, -30, -10 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32556.dat"
          , { file = "32556.dat"
            , hidden = True
            , movedTo = Just "32556a.dat"
            , category = "Technic"
            , bbox = { min = ( -30, -8, -8 ), max = ( 30, 7.39, 8 ) }
            , bodyBox = { min = ( -30, -8, -8 ), max = ( 30, 7.39, 8 ) }
            , connectors =
                [ { kind = PinMale, position = ( -20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect2.dat" }
                , { kind = PinMale, position = ( 20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32556a.dat"
          , { file = "32556a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -30, -8, -8 ), max = ( 30, 7.39, 8 ) }
            , bodyBox = { min = ( -30, -8, -8 ), max = ( 30, 7.39, 8 ) }
            , connectors =
                [ { kind = PinMale, position = ( -20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect2.dat" }
                , { kind = PinMale, position = ( 20, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32905.dat"
          , { file = "32905.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -12.7, -12.7, -20 ), max = ( 12.7, 12.7, 20 ) }
            , bodyBox = { min = ( -12.7, -12.7, -20 ), max = ( 12.7, 12.7, 20 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, -0.75 ), axis = ( 0, 0, 1 ), length = 38.5, primitive = "axl4hol2.dat axl4hol3.dat axl4hole.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "35442.dat"
          , { file = "35442.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -33.42, -4, -37.5 ), max = ( 33.42, 8, 37.5 ) }
            , bodyBox = { min = ( -33.42, 0, -37.5 ), max = ( 33.42, 8, 37.5 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud18a.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "studa.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "studa.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "studa.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "studa.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3623.dat"
          , { file = "3623.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -30, -4, -10 ), max = ( 30, 8, 10 ) }
            , bodyBox = { min = ( -30, 0, -10 ), max = ( 30, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3648b.dat"
          , { file = "3648b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -32.39, -32.39, -9.62 ), max = ( 32.39, 32.39, 9.63 ) }
            , bodyBox = { min = ( -32.39, -32.39, -9.62 ), max = ( 32.39, 32.39, 9.63 ) }
            , connectors = []
            , gearTeeth = [ { primitive = "tooth24.dat", count = 24 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3650.dat"
          , { file = "3650.dat"
            , hidden = True
            , movedTo = Just "3650c.dat"
            , category = "Technic"
            , bbox = { min = ( -32.98, -32.98, -8 ), max = ( 32.98, 32.98, 12 ) }
            , bodyBox = { min = ( -32.98, -32.98, -8 ), max = ( 32.98, 32.98, 12 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 2 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" } ]
            , gearTeeth = [ { primitive = "tooth24b.dat", count = 24 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3650c.dat"
          , { file = "3650c.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -32.98, -32.98, -8 ), max = ( 32.98, 32.98, 12 ) }
            , bodyBox = { min = ( -32.98, -32.98, -8 ), max = ( 32.98, 32.98, 12 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 2 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" } ]
            , gearTeeth = [ { primitive = "tooth24b.dat", count = 24 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3650b.dat"
          , { file = "3650b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -32.98, -32.98, -8 ), max = ( 32.98, 32.98, 12 ) }
            , bodyBox = { min = ( -32.98, -32.98, -8 ), max = ( 32.98, 32.98, 12 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 2 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" } ]
            , gearTeeth = [ { primitive = "tooth24a.dat", count = 24 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3679.dat"
          , { file = "3679.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Turntable"
            , bbox = { min = ( -17.5, -4, -17.5 ), max = ( 17.5, 8, 17.5 ) }
            , bodyBox = { min = ( -17.5, 0, -17.5 ), max = ( 17.5, 8, 17.5 ) }
            , connectors =
                [ { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3680.dat"
          , { file = "3680.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Turntable"
            , bbox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3700.dat"
          , { file = "3700.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = PinHole, position = ( 0, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3701.dat"
          , { file = "3701.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -40, -4, -10 ), max = ( 40, 24, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = PinHole, position = ( -20, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 20, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3702.dat"
          , { file = "3702.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -80, -4, -10 ), max = ( 80, 24, 10 ) }
            , bodyBox = { min = ( -80, 0, -10 ), max = ( 80, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = PinHole, position = ( -60, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -40, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -20, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 20, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 40, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 60, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = Stud, position = ( -70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3703.dat"
          , { file = "3703.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -160, -4, -10 ), max = ( 160, 24, 10 ) }
            , bodyBox = { min = ( -160, 0, -10 ), max = ( 160, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -140, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -120, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -100, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -80, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 60, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 80, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 100, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 120, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 140, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = PinHole, position = ( -140, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -120, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -100, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -80, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -60, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -40, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -20, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 20, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 40, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 60, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 80, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 100, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 120, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 140, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = Stud, position = ( -150, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -130, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -110, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -90, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 90, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 110, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 130, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 150, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3708.dat"
          , { file = "3708.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -119.5, -6, -6 ), max = ( 119.5, 6, 6 ) }
            , bodyBox = { min = ( -119.5, -6, -6 ), max = ( 119.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 239, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3709b.dat"
          , { file = "3709b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -40, -4, -20 ), max = ( 40, 8, 20 ) }
            , bodyBox = { min = ( -40, 0, -20 ), max = ( 40, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3711.dat"
          , { file = "3711.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9.75, -5, -5 ), max = ( 9.75, 5, 21 ) }
            , bodyBox = { min = ( -9.75, -5, -5 ), max = ( 9.75, 5, 21 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "30104k01.dat"
          , { file = "30104k01.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Chain"
            , bbox = { min = ( -8, -4, -8 ), max = ( 8, 8, 20 ) }
            , bodyBox = { min = ( -8, 0, -8 ), max = ( 8, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "30104k02.dat"
          , { file = "30104k02.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Chain"
            , bbox = { min = ( -5.5, -14.5, -1.5 ), max = ( 5.5, 5.5, 1.5 ) }
            , bodyBox = { min = ( -5.5, -14.5, -1.5 ), max = ( 5.5, 5.5, 1.5 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "92338-f1.dat"
          , { file = "92338-f1.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Chain"
            , bbox = { min = ( -8, -4, -8 ), max = ( 8, 8, 108 ) }
            , bodyBox = { min = ( -8, -4, -8 ), max = ( 8, 8, 108 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 0, 8, 100 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 0, 100 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "92338-f2.dat"
          , { file = "92338-f2.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Chain"
            , bbox = { min = ( -8, -4, -8 ), max = ( 8, 15.7, 108 ) }
            , bodyBox = { min = ( -8, -3.19, -8 ), max = ( 8, 15.7, 108 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 0, 8, 100 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 0, 100 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3713.dat"
          , { file = "3713.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -9, -9, -10 ), max = ( 9, 9, 10 ) }
            , bodyBox = { min = ( -9, -9, -10 ), max = ( 9, 9, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3737.dat"
          , { file = "3737.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -99.5, -6, -6 ), max = ( 99.5, 6, 6 ) }
            , bodyBox = { min = ( -99.5, -6, -6 ), max = ( 99.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 199, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3749.dat"
          , { file = "3749.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -8, -8 ), max = ( 19.5, 8, 8 ) }
            , bodyBox = { min = ( -20, -8, -8 ), max = ( 19.5, 8, 8 ) }
            , connectors =
                [ { kind = AxleMale, position = ( 9.75, 0, 0 ), axis = ( 1, 0, 0 ), length = 19.5, primitive = "axleend20.dat" }
                , { kind = PinMale, position = ( -10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect8.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3794a.dat"
          , { file = "3794a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3811.dat"
          , { file = "3811.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Baseplate"
            , bbox = { min = ( -320, -4, -320 ), max = ( 320, 4, 320 ) }
            , bodyBox = { min = ( -320, 0, -320 ), max = ( 320, 4, 320 ) }
            , connectors =
                [ { kind = Stud, position = ( -310, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -310, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -290, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -270, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -250, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -230, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -210, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -190, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -170, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 170, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 190, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 210, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 230, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 250, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 270, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 290, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 170 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 190 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 210 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 230 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 250 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 270 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 290 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 310, 0, 310 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3894.dat"
          , { file = "3894.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -60, -4, -10 ), max = ( 60, 24, 10 ) }
            , bodyBox = { min = ( -60, 0, -10 ), max = ( 60, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = AntiStud, position = ( 40, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = PinHole, position = ( -40, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( -20, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 0, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 20, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 40, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3937.dat"
          , { file = "3937.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -20, 2, -10 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 2, -10 ), max = ( 20, 24, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3938.dat"
          , { file = "3938.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 16, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 16, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4000.dat"
          , { file = "4000.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Ladder"
            , bbox = { min = ( -266, -21, -35 ), max = ( 46, 34, 35 ) }
            , bodyBox = { min = ( -266, -21, -35 ), max = ( 46, 34, 35 ) }
            , connectors =
                [ { kind = BarCandidate, position = ( -110, -17, -31 ), axis = ( 1, 0, 0 ), length = 312, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( -110, -17, 31 ), axis = ( 1, 0, 0 ), length = 312, primitive = "cyli r4" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4022.dat"
          , { file = "4022.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Train"
            , bbox = { min = ( -65, 0, -54 ), max = ( 65, 40, 20 ) }
            , bodyBox = { min = ( -65, 0, -54 ), max = ( 65, 40, 20 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4073.dat"
          , { file = "4073.dat"
            , hidden = True
            , movedTo = Just "6141.dat"
            , category = "Technic"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4085.dat"
          , { file = "4085.dat"
            , hidden = True
            , movedTo = Just "4085c.dat"
            , category = "Technic"
            , bbox = { min = ( -10, -4, -24 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -24 ), max = ( 10, 8, 10 ) }
            , connectors =
                [ { kind = Clip, position = ( 0, 4, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clip2.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4085c.dat"
          , { file = "4085c.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -10, -4, -24 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -24 ), max = ( 10, 8, 10 ) }
            , connectors =
                [ { kind = Clip, position = ( 0, 4, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clip2.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4143.dat"
          , { file = "4143.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -17.88, -18, -4 ), max = ( 17.88, 18, 3 ) }
            , bodyBox = { min = ( -17.88, -18, -4 ), max = ( 17.88, 18, 3 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, -2 ), axis = ( 0, 0, 1 ), length = 4, primitive = "axlehol2.dat axlehole.dat" } ]
            , gearTeeth = [ { primitive = "toothb14.dat", count = 14 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4185.dat"
          , { file = "4185.dat"
            , hidden = True
            , movedTo = Just "4185a.dat"
            , category = "Technic"
            , bbox = { min = ( -30, -30, -5 ), max = ( 30, 30, 5 ) }
            , bodyBox = { min = ( -30, -30, -5 ), max = ( 30, 30, 5 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 10, primitive = "axlehol5.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4185a.dat"
          , { file = "4185a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -30, -30, -5 ), max = ( 30, 30, 5 ) }
            , bodyBox = { min = ( -30, -30, -5 ), max = ( 30, 30, 5 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 10, primitive = "axlehol5.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4265c.dat"
          , { file = "4265c.dat"
            , hidden = True
            , movedTo = Just "32123.dat"
            , category = "Technic"
            , bbox = { min = ( -9, -9, -5 ), max = ( 9, 9, 5 ) }
            , bodyBox = { min = ( -9, -9, -5 ), max = ( 9, 9, 5 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 10, primitive = "axl2hole.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32123.dat"
          , { file = "32123.dat"
            , hidden = True
            , movedTo = Just "32123a.dat"
            , category = "Technic"
            , bbox = { min = ( -9, -9, -5 ), max = ( 9, 9, 5 ) }
            , bodyBox = { min = ( -9, -9, -5 ), max = ( 9, 9, 5 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 10, primitive = "axl2hole.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4275.dat"
          , { file = "4275.dat"
            , hidden = True
            , movedTo = Just "4275b.dat"
            , category = "Technic"
            , bbox = { min = ( -20, -4, -10 ), max = ( 34, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 34, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = HingeFinger, position = ( 20, 4, 0 ), axis = ( -1, 0, 0 ), length = 0, primitive = "h2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4276.dat"
          , { file = "4276.dat"
            , hidden = True
            , movedTo = Just "4276b.dat"
            , category = "Technic"
            , bbox = { min = ( -20, -4, -10 ), max = ( 34, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 34, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = HingeFinger, position = ( 20, 4, 0 ), axis = ( -1, 0, 0 ), length = 0, primitive = "h1.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4315.dat"
          , { file = "4315.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -40, -4, -18 ), max = ( 40, 8, 10 ) }
            , bodyBox = { min = ( -40, 0, -18 ), max = ( 40, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44294.dat"
          , { file = "44294.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -69.5, -6, -6 ), max = ( 69.5, 6, 6 ) }
            , bodyBox = { min = ( -69.5, -6, -6 ), max = ( 69.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 139, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44301.dat"
          , { file = "44301.dat"
            , hidden = True
            , movedTo = Just "44301a.dat"
            , category = "Technic"
            , bbox = { min = ( -20, -5.38, -10 ), max = ( 35.35, 8, 10 ) }
            , bodyBox = { min = ( -20, -5.38, -10 ), max = ( 35.35, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = ClickHinge, position = ( 20, 2, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh6.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44301a.dat"
          , { file = "44301a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -20, -5.38, -10 ), max = ( 35.35, 8, 10 ) }
            , bodyBox = { min = ( -20, -5.38, -10 ), max = ( 35.35, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = ClickHinge, position = ( 20, 2, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh6.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44302.dat"
          , { file = "44302.dat"
            , hidden = True
            , movedTo = Just "44302a.dat"
            , category = "Technic"
            , bbox = { min = ( -20, -4, -10 ), max = ( 36, 8, 10 ) }
            , bodyBox = { min = ( -20, -4, -10 ), max = ( 36, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = ClickHinge, position = ( 26, 2, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh4.dat" }
                , { kind = ClickHinge, position = ( 26, 2, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh4.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44302a.dat"
          , { file = "44302a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -20, -4, -10 ), max = ( 36, 8, 10 ) }
            , bodyBox = { min = ( -20, -4, -10 ), max = ( 36, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = ClickHinge, position = ( 26, 2, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh4.dat" }
                , { kind = ClickHinge, position = ( 26, 2, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh4.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44568.dat"
          , { file = "44568.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -40, -5.38, -25.35 ), max = ( 40, 8, 10 ) }
            , bodyBox = { min = ( -40, -5.38, -25.35 ), max = ( 40, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = ClickHinge, position = ( -20, 2, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh6d.dat" }
                , { kind = ClickHinge, position = ( 20, 2, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh6u.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44570.dat"
          , { file = "44570.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -40, -4, -40 ), max = ( 40, 8, 36 ) }
            , bodyBox = { min = ( -40, -4, -40 ), max = ( 40, 8, 36 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "1-4stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = ClickHinge, position = ( -20, 2, 26 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh4.dat" }
                , { kind = ClickHinge, position = ( -20, 2, 26 ), axis = ( 0, 1, 0 ), length = 0, primitive = "clh4.dat" }
                , { kind = ClickHinge, position = ( 20, 2, 26 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clh4.dat" }
                , { kind = ClickHinge, position = ( 20, 2, 26 ), axis = ( 0, 1, 0 ), length = 0, primitive = "clh4.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = [ { position = ( 0, 8, -20 ), faces = [ ( -1, -1 ), ( 0, -1 ), ( 1, -1 ) ] } ]
            , unresolved = []
            }
          )
        , ( "4459.dat"
          , { file = "4459.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -8, -8 ), max = ( 20, 8, 8 ) }
            , bodyBox = { min = ( -20, -8, -8 ), max = ( 20, 8, 8 ) }
            , connectors =
                [ { kind = PinMaleFriction, position = ( -10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric.dat" }
                , { kind = PinMaleFriction, position = ( 10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4519.dat"
          , { file = "4519.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -29.5, -6, -6 ), max = ( 29.5, 6, 6 ) }
            , bodyBox = { min = ( -29.5, -6, -6 ), max = ( 29.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 59, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4593.dat"
          , { file = "4593.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -4, -38, -4 ), max = ( 4, 4, 4 ) }
            , bodyBox = { min = ( -4, -38, -4 ), max = ( 4, 4, 4 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4716.dat"
          , { file = "4716.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -12.7, -12.7, -20 ), max = ( 12.7, 12.7, 20 ) }
            , bodyBox = { min = ( -12.7, -12.7, -20 ), max = ( 12.7, 12.7, 20 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 40, primitive = "axlehol2.dat axlehole.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "51739.dat"
          , { file = "51739.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Wing"
            , bbox = { min = ( -38.5, -4, -20 ), max = ( 38.5, 8, 20 ) }
            , bodyBox = { min = ( -38.5, 0, -20 ), max = ( 38.5, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "53585.dat"
          , { file = "53585.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -12.81, -9.6, -12.81 ), max = ( 12.81, 9.6, 12.81 ) }
            , bodyBox = { min = ( -12.81, -9.6, -12.81 ), max = ( 12.81, 9.6, 12.81 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 15, primitive = "axlehol2.dat axlehol6.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "55013.dat"
          , { file = "55013.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -79.5, -8, -8 ), max = ( 80, 8, 8 ) }
            , bodyBox = { min = ( -79.5, -8, -8 ), max = ( 80, 8, 8 ) }
            , connectors = [ { kind = AxleMale, position = ( -0.75, 0, 0 ), axis = ( 1, 0, 0 ), length = 157.5, primitive = "axleend2.dat axlehol2.dat axlehol8.dat axlehol9.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "60176.dat"
          , { file = "60176.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Constraction"
            , bbox = { min = ( -20, -10, -29.25 ), max = ( 20, 10, 30 ) }
            , bodyBox = { min = ( -20, -10, -29.25 ), max = ( 20, 10, 30 ) }
            , connectors =
                [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 39, primitive = "axl3ho10.dat axl3hol2.dat axl3hol3.dat axl3hol8.dat axl3hol9.dat" }
                , { kind = AxleHole, position = ( 0, 0, 20 ), axis = ( 0, 1, 0 ), length = 20, primitive = "axlehol2.dat axlehol5.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "60485.dat"
          , { file = "60485.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -89.5, -6, -6 ), max = ( 89.5, 6, 6 ) }
            , bodyBox = { min = ( -89.5, -6, -6 ), max = ( 89.5, 6, 6 ) }
            , connectors = [ { kind = AxleMale, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 179, primitive = "axleend2.dat axlehol8.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "60592.dat"
          , { file = "60592.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Window"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 48, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 48, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6141.dat"
          , { file = "6141.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "61485.dat"
          , { file = "61485.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Turntable"
            , bbox = { min = ( -40, -4, -40 ), max = ( 40, 8, 40 ) }
            , bodyBox = { min = ( -40, -4, -40 ), max = ( 40, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6587.dat"
          , { file = "6587.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -29.5, -8, -8 ), max = ( 34, 8, 8 ) }
            , bodyBox = { min = ( -29.5, -8, -8 ), max = ( 30, 8, 8 ) }
            , connectors =
                [ { kind = AxleMale, position = ( -0.75, 0, 0 ), axis = ( 1, 0, 0 ), length = 57.5, primitive = "axleend2.dat axlehol2.dat axlehol8.dat axlehol9.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 1, 0, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6589.dat"
          , { file = "6589.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -16, -16, -3 ), max = ( 16, 16, 7 ) }
            , bodyBox = { min = ( -16, -16, -3 ), max = ( 16, 16, 7 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 3.5 ), axis = ( 0, 0, 1 ), length = 7, primitive = "axlehol6.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6628.dat"
          , { file = "6628.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -18, -8, -8 ), max = ( 20, 8, 8 ) }
            , bodyBox = { min = ( -18, -8, -8 ), max = ( 20, 8, 8 ) }
            , connectors = [ { kind = PinMaleFriction, position = ( 10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "confric4.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "69778.dat"
          , { file = "69778.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -17.7, -17.7, -10 ), max = ( 17.7, 17.7, 10 ) }
            , bodyBox = { min = ( -17.7, -17.7, -10 ), max = ( 17.7, 17.7, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, -0.5 ), axis = ( 0, 0, 1 ), length = 19, primitive = "axl3ho10.dat axl3hol2.dat axl3hol8.dat axl3hol9.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "85861.dat"
          , { file = "85861.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "87079.dat"
          , { file = "87079.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -40, 0, -20 ), max = ( 40, 8, 20 ) }
            , bodyBox = { min = ( -40, 0, -20 ), max = ( 40, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "87083.dat"
          , { file = "87083.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -39.5, -8, -8 ), max = ( 40, 8, 8 ) }
            , bodyBox = { min = ( -39.5, -8, -8 ), max = ( 40, 8, 8 ) }
            , connectors = [ { kind = AxleMale, position = ( -0.75, 0, 0 ), axis = ( 1, 0, 0 ), length = 77.5, primitive = "axleend2.dat axlehol2.dat axlehol8.dat axlehol9.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "92013.dat"
          , { file = "92013.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -20, -4, -20 ), max = ( 49.25, 24, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 49.25, 24, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AxleHole, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 16, primitive = "axl3ho10.dat axl3hol2.dat axl3hol3.dat axl3hol8.dat axl3hol9.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "95188.dat"
          , { file = "95188.dat"
            , hidden = True
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( 0, -4, -120 ), max = ( 120, 24, 0 ) }
            , bodyBox = { min = ( 0, 0, -120 ), max = ( 120, 24, 0 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 20, 24, -100 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 20, 24, -80 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 40, 24, -100 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 40, 24, -80 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 40, 24, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 24, -80 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 60, 24, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 60, 24, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 24, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 80, 24, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 80, 24, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 100, 24, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 100, 24, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 10, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "98138.dat"
          , { file = "98138.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4o.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "99009.dat"
          , { file = "99009.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -29, -4, -27 ), max = ( 29, 29, 27 ) }
            , bodyBox = { min = ( -29, -4, -27 ), max = ( 29, 29, 27 ) }
            , connectors =
                [ { kind = PinHole, position = ( -20, 20, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "connhole.dat" }
                , { kind = PinHole, position = ( 20, 20, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "connhole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "99010.dat"
          , { file = "99010.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -36.8, -29, -36.8 ), max = ( 36.8, 10, 36.8 ) }
            , bodyBox = { min = ( -36.8, -29, -36.8 ), max = ( 36.8, 10, 36.8 ) }
            , connectors =
                [ { kind = PinHole, position = ( -20, -20, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 20, -20, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2711.dat"
          , { file = "2711.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -50, -4, -10 ), max = ( 50, 8, 10 ) }
            , bodyBox = { min = ( -50, 0, -10 ), max = ( 50, 8, 10 ) }
            , connectors =
                [ { kind = AxleHole, position = ( 0, 4, 0 ), axis = ( 0, 1, 0 ), length = 8, primitive = "axlehol2.dat axlehole.dat" }
                , { kind = Stud, position = ( -20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32125.dat"
          , { file = "32125.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -44.56, -4, -29.91 ), max = ( 44.56, 8, 50 ) }
            , bodyBox = { min = ( -44.56, 0, -29.91 ), max = ( 44.56, 8, 50 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -25.98, 8, -15 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 30 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 25.98, 8, -15 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AxleHole, position = ( 0, 4, 0 ), axis = ( 0, 1, 0 ), length = 8, primitive = "axlehol4.dat" }
                , { kind = Stud, position = ( -34.64, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -17.32, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 0, 0, 20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 0, 0, 40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 17.32, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 34.64, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3958.dat"
          , { file = "3958.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -60, -4, -60 ), max = ( 60, 8, 60 ) }
            , bodyBox = { min = ( -60, 0, -60 ), max = ( 60, 8, 60 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6541.dat"
          , { file = "6541.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = PinHole, position = ( 0, 10, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "41539.dat"
          , { file = "41539.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -80, -4, -80 ), max = ( 80, 8, 80 ) }
            , bodyBox = { min = ( -80, 0, -80 ), max = ( 80, 8, 80 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 8, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -70, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "89678.dat"
          , { file = "89678.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -20, -8, -8 ), max = ( 4, 8, 8 ) }
            , bodyBox = { min = ( -20, -8, -8 ), max = ( 0, 8, 8 ) }
            , connectors =
                [ { kind = PinMaleFriction, position = ( -10, 0, 0 ), axis = ( 1, 0, 0 ), length = 20, primitive = "connect.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 1, 0, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "15573.dat"
          , { file = "15573.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "87580.dat"
          , { file = "87580.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "25269.dat"
          , { file = "25269.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "24246.dat"
          , { file = "24246.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "39739.dat"
          , { file = "39739.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -13, 0, -10.1 ), max = ( 10.1, 8, 13 ) }
            , bodyBox = { min = ( -13, 0, -10.1 ), max = ( 10.1, 8, 13 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2412b.dat"
          , { file = "2412b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2412.dat"
          , { file = "2412.dat"
            , hidden = True
            , movedTo = Just "2412a.dat"
            , category = "Tile"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2412a.dat"
          , { file = "2412a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4600.dat"
          , { file = "4600.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -34, -4, -20 ), max = ( 34, 9.99, 20 ) }
            , bodyBox = { min = ( -34, 0, -20 ), max = ( 34, 9.99, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4f2w.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = WheelPin, position = ( -27, 5, 0 ), axis = ( 1, 0, 0 ), length = 14, primitive = "wpin2.dat" }
                , { kind = WheelPin, position = ( 27, 5, 0 ), axis = ( 1, 0, 0 ), length = 14, primitive = "wpin2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4488.dat"
          , { file = "4488.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -20, -4, -20 ), max = ( 34, 16, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 34, 16, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 10, 16, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = WheelPin, position = ( 27, 5, 0 ), axis = ( 1, 0, 0 ), length = 14, primitive = "wpin2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "24326.dat"
          , { file = "24326.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -44, -4, -40 ), max = ( 44, 16, 40 ) }
            , bodyBox = { min = ( -44, 0, -40 ), max = ( 44, 16, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, -30 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 30 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 16, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4f2w.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 8, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( -10, 8, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 8, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 8, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = WheelPin, position = ( -38, 5, -20 ), axis = ( 1, 0, 0 ), length = 12, primitive = "wpin.dat" }
                , { kind = WheelPin, position = ( -38, 5, 20 ), axis = ( 1, 0, 0 ), length = 12, primitive = "wpin.dat" }
                , { kind = WheelPin, position = ( 38, 5, -20 ), axis = ( 1, 0, 0 ), length = 12, primitive = "wpin.dat" }
                , { kind = WheelPin, position = ( 38, 5, 20 ), axis = ( 1, 0, 0 ), length = 12, primitive = "wpin.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4624.dat"
          , { file = "4624.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -10, -10, -8 ), max = ( 10, 10, 8 ) }
            , bodyBox = { min = ( -10, -10, -8 ), max = ( 10, 10, 8 ) }
            , connectors = [ { kind = BarCandidate, position = ( 0, 0, 3 ), axis = ( 0, 0, 1 ), length = 10, primitive = "cyli r4" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3641.dat"
          , { file = "3641.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -18, -18, -8 ), max = ( 18, 18, 8 ) }
            , bodyBox = { min = ( -18, -18, -8 ), max = ( 18, 18, 8 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6014b.dat"
          , { file = "6014b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -13, -13, -20 ), max = ( 13, 13, 8 ) }
            , bodyBox = { min = ( -13, -13, -20 ), max = ( 13, 13, 8 ) }
            , connectors = [ { kind = PinHole, position = ( 0, 0, 4.25 ), axis = ( 0, 0, 1 ), length = 7.5, primitive = "wpinhol2.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6015.dat"
          , { file = "6015.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -25, -25, -14 ), max = ( 25, 25, 14 ) }
            , bodyBox = { min = ( -25, -25, -14 ), max = ( 25, 25, 14 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "56890.dat"
          , { file = "56890.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -30, -30, -14 ), max = ( 30, 30, 14 ) }
            , bodyBox = { min = ( -30, -30, -14 ), max = ( 30, 30, 14 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "42610.dat"
          , { file = "42610.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -14, -14, -10 ), max = ( 14, 14, 10 ) }
            , bodyBox = { min = ( -14, -14, -10 ), max = ( 14, 14, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "50951.dat"
          , { file = "50951.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -19, -19, -8 ), max = ( 19, 19, 8 ) }
            , bodyBox = { min = ( -19, -19, -8 ), max = ( 19, 19, 8 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "55982.dat"
          , { file = "55982.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -21, -21, -17 ), max = ( 21, 21, 20 ) }
            , bodyBox = { min = ( -21, -21, -17 ), max = ( 21, 21, 20 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 10 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol2.dat axlehole.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "55981.dat"
          , { file = "55981.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -21, -21, -20 ), max = ( 21, 21, 20 ) }
            , bodyBox = { min = ( -21, -21, -20 ), max = ( 21, 21, 20 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "56891.dat"
          , { file = "56891.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -46, -46, -28 ), max = ( 46, 46, 17 ) }
            , bodyBox = { min = ( -46, -46, -28 ), max = ( 46, 46, 17 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "56145.dat"
          , { file = "56145.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -38, -38, -25 ), max = ( 38, 38, 25 ) }
            , bodyBox = { min = ( -38, -38, -25 ), max = ( 38, 38, 25 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, -10 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axl3hole.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "44309.dat"
          , { file = "44309.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -54, -54, -27 ), max = ( 54, 54, 27 ) }
            , bodyBox = { min = ( -54, -54, -27 ), max = ( 54, 54, 27 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "50745.dat"
          , { file = "50745.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -40, -8, -28 ), max = ( 40, 40, 20 ) }
            , bodyBox = { min = ( -40, -8, -28 ), max = ( 40, 40, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3823.dat"
          , { file = "3823.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -40, -4, -30 ), max = ( 40, 48, 10 ) }
            , bodyBox = { min = ( -40, 0, -30 ), max = ( 40, 48, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -30, 48, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -20, 48, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 48, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 48, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 30, 48, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3829c01.dat"
          , { file = "3829c01.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -20, -38.72, -10.24 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, -38.72, -10.24 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = BarCandidate, position = ( 0, -23.56, -3.92 ), axis = ( 0, 0.6, -0.8 ), length = 9.2, primitive = "cyli r4" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4079.dat"
          , { file = "4079.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -20, -40, -20 ), max = ( 20, 8, 25 ) }
            , bodyBox = { min = ( -20, -40, -20 ), max = ( 20, 8, 25 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4589.dat"
          , { file = "4589.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Cone"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AxleHole, position = ( 0, 15, 0 ), axis = ( 0, 1, 0 ), length = 6, primitive = "axlehol2.dat axlehol3.dat axlehole.dat" }
                , { kind = HollowStudBore, position = ( 0, 6, 0 ), axis = ( 0, 1, 0 ), length = 12, primitive = "cyli r4" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3941.dat"
          , { file = "3941.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 24, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 24, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AxleHole, position = ( 0, 10, 0 ), axis = ( 0, 1, 0 ), length = 20, primitive = "axlehol2.dat axlehol3.dat axlehole.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud10.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud10.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud10.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud10.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4032b.dat"
          , { file = "4032b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AxleHole, position = ( 0, 2, 0 ), axis = ( 0, 1, 0 ), length = 4, primitive = "axl2ho10.dat axl2hol2.dat axl2hol3.dat axl2hol8.dat axl2hol9.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud10.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud10.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud10.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud10.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "87994.dat"
          , { file = "87994.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bar"
            , bbox = { min = ( -4, 0, -4 ), max = ( 4, 60, 4 ) }
            , bodyBox = { min = ( -4, 0, -4 ), max = ( 4, 60, 4 ) }
            , connectors = [ { kind = BarCandidate, position = ( 0, 30, 0 ), axis = ( 0, 1, 0 ), length = 60, primitive = "cyli r4" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "61252.dat"
          , { file = "61252.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -10, -5.45, -24.03 ), max = ( 10, 9.45, 10 ) }
            , bodyBox = { min = ( -10, -5.45, -24.03 ), max = ( 10, 9.45, 10 ) }
            , connectors =
                [ { kind = Clip, position = ( 0, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clip6.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "98283.dat"
          , { file = "98283.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "30136.dat"
          , { file = "30136.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -20, -4, -9.9 ), max = ( 20, 24, 9.9 ) }
            , bodyBox = { min = ( -20, 0, -9.9 ), max = ( 20, 24, 9.9 ) }
            , connectors =
                [ { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "85984.dat"
          , { file = "85984.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -20, -15.6, -10 ), max = ( 20, 0, 10 ) }
            , bodyBox = { min = ( -20, -15.6, -10 ), max = ( 20, 0, 10 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "60481a.dat"
          , { file = "60481a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -30 ), max = ( 10, 48, 10 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 10, 48, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4460b.dat"
          , { file = "4460b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -30 ), max = ( 10, 72, 10 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 10, 72, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3665b.dat"
          , { file = "3665b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -30 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 4, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2s2.dat" }
                , { kind = Stud, position = ( 0, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3660b.dat"
          , { file = "3660b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -20, -4, -30 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -30 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 4, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2s2.dat" }
                , { kind = AntiStud, position = ( 10, 4, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2s2.dat" }
                , { kind = Stud, position = ( -10, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3747b.dat"
          , { file = "3747b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -20, -4, -50 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -50 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = HollowStudBore, position = ( -10, 7.05, -20 ), axis = ( 0, 1, 0 ), length = 14.09, primitive = "cyli r4" }
                , { kind = HollowStudBore, position = ( 10, 7.05, -20 ), axis = ( 0, 1, 0 ), length = 14.09, primitive = "cyli r4" }
                , { kind = Stud, position = ( -10, 0, -40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -10, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 10, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "11477.dat"
          , { file = "11477.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -16, -20 ), max = ( 10, 0, 20 ) }
            , bodyBox = { min = ( -10, -16, -20 ), max = ( 10, 0, 20 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "15068.dat"
          , { file = "15068.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -20, -16, -20 ), max = ( 20, 0, 20 ) }
            , bodyBox = { min = ( -20, -16, -20 ), max = ( 20, 0, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, -8, 10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 0, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4162.dat"
          , { file = "4162.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -80, 0, -10 ), max = ( 80, 8, 10 ) }
            , bodyBox = { min = ( -80, 0, -10 ), max = ( 80, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "63864.dat"
          , { file = "63864.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -30, 0, -10 ), max = ( 30, 8, 10 ) }
            , bodyBox = { min = ( -30, 0, -10 ), max = ( 30, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "14719.dat"
          , { file = "14719.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -10, 0, -10 ), max = ( 30, 8, 30 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 30, 8, 30 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "14769.dat"
          , { file = "14769.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "26603.dat"
          , { file = "26603.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -30, 0, -20 ), max = ( 30, 8, 20 ) }
            , bodyBox = { min = ( -30, 0, -20 ), max = ( 30, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 10, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "60601.dat"
          , { file = "60601.dat"
            , hidden = True
            , movedTo = Nothing
            , category = "Glass"
            , bbox = { min = ( -16.5, 2, -7 ), max = ( 16.5, 41, -3 ) }
            , bodyBox = { min = ( -16.5, 2, -7 ), max = ( 16.5, 41, -3 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "87552.dat"
          , { file = "87552.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Panel"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 48, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 48, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 48, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4490.dat"
          , { file = "4490.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Arch"
            , bbox = { min = ( -30, -4, -10 ), max = ( 30, 24, 10 ) }
            , bodyBox = { min = ( -30, 0, -10 ), max = ( 30, 24, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3659.dat"
          , { file = "3659.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Arch"
            , bbox = { min = ( -40, -4, -10 ), max = ( 40, 24, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 24, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3032.dat"
          , { file = "3032.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -60, -4, -40 ), max = ( 60, 8, 40 ) }
            , bodyBox = { min = ( -60, 0, -40 ), max = ( 60, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3035.dat"
          , { file = "3035.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -80, -4, -40 ), max = ( 80, 8, 40 ) }
            , bodyBox = { min = ( -80, 0, -40 ), max = ( 80, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3036.dat"
          , { file = "3036.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -80, -4, -60 ), max = ( 80, 8, 60 ) }
            , bodyBox = { min = ( -80, 0, -60 ), max = ( 80, 8, 60 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -60, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3030.dat"
          , { file = "3030.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -100, -4, -40 ), max = ( 100, 8, 40 ) }
            , bodyBox = { min = ( -100, 0, -40 ), max = ( 100, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -80, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3029.dat"
          , { file = "3029.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -120, -4, -40 ), max = ( 120, 8, 40 ) }
            , bodyBox = { min = ( -120, 0, -40 ), max = ( 120, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -100, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3028.dat"
          , { file = "3028.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -120, -4, -60 ), max = ( 120, 8, 60 ) }
            , bodyBox = { min = ( -120, 0, -60 ), max = ( 120, 8, 60 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -100, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -110, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3027.dat"
          , { file = "3027.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -160, -4, -60 ), max = ( 160, 8, 60 ) }
            , bodyBox = { min = ( -160, 0, -60 ), max = ( 160, 8, 60 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -140, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -140, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -140, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -140, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -140, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -120, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -120, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -120, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -120, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -120, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -100, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -80, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -60, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( -20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 20, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 60, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 80, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 100, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 120, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 120, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 120, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 120, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 120, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 140, 8, -40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 140, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 140, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 140, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 140, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -150, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4477.dat"
          , { file = "4477.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -100, -4, -10 ), max = ( 100, 8, 10 ) }
            , bodyBox = { min = ( -100, 0, -10 ), max = ( 100, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( -20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 60, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 80, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -90, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3867.dat"
          , { file = "3867.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Baseplate"
            , bbox = { min = ( -160, -4, -160 ), max = ( 160, 4, 160 ) }
            , bodyBox = { min = ( -160, 0, -160 ), max = ( 160, 4, 160 ) }
            , connectors =
                [ { kind = Stud, position = ( -150, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -150, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -130, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -110, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -90, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -70, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -50, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 70, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 90, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 110, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 130, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 50 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 70 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 90 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 110 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 130 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 150, 0, 150 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "35464.dat"
          , { file = "35464.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -16, -10 ), max = ( 10, 0, 10 ) }
            , bodyBox = { min = ( -10, -16, -10 ), max = ( 10, 0, 10 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 0, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud23d.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "24201.dat"
          , { file = "24201.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 15.94, 30 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 15.94, 30 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 3.43, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2s2.dat" }
                , { kind = AntiStud, position = ( 0, 10.71, 20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2s2.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 8, 20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3044b.dat"
          , { file = "3044b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, 0, -20 ), max = ( 10, 24, 20 ) }
            , bodyBox = { min = ( -10, 0, -20 ), max = ( 10, 24, 20 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3048b.dat"
          , { file = "3048b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4286.dat"
          , { file = "4286.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -50 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -50 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, -30 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3678b.dat"
          , { file = "3678b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -20, -4, -30 ), max = ( 20, 48, 10 ) }
            , bodyBox = { min = ( -20, 0, -30 ), max = ( 20, 48, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 48, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "93273.dat"
          , { file = "93273.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -16, -40 ), max = ( 10, 0, 40 ) }
            , bodyBox = { min = ( -10, -16, -40 ), max = ( 10, 0, 40 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, -8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "50950.dat"
          , { file = "50950.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, 0, -30 ), max = ( 10, 24, 30 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 10, 24, 30 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "61678.dat"
          , { file = "61678.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, 0, -40 ), max = ( 10, 24, 40 ) }
            , bodyBox = { min = ( -10, 0, -40 ), max = ( 10, 24, 40 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3045.dat"
          , { file = "3045.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -30 ), max = ( 30, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 30, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 10, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3046.dat"
          , { file = "3046.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -30 ), max = ( 30, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -30 ), max = ( 30, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 10, 24, -10 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 0, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 20, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "60593.dat"
          , { file = "60593.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Window"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 72, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 72, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "60602.dat"
          , { file = "60602.dat"
            , hidden = True
            , movedTo = Nothing
            , category = "Glass"
            , bbox = { min = ( -16.5, 2, -7 ), max = ( 16.5, 65, -3 ) }
            , bodyBox = { min = ( -16.5, 2, -7 ), max = ( 16.5, 65, -3 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4865b.dat"
          , { file = "4865b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Panel"
            , bbox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "30413.dat"
          , { file = "30413.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Panel"
            , bbox = { min = ( -40, 0, -10 ), max = ( 40, 24, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3633.dat"
          , { file = "3633.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Fence"
            , bbox = { min = ( -40, 0, -10 ), max = ( 40, 24, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = AntiStud, position = ( 20, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3455.dat"
          , { file = "3455.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Arch"
            , bbox = { min = ( -60, -4, -10 ), max = ( 60, 24, 10 ) }
            , bodyBox = { min = ( -60, 0, -10 ), max = ( 60, 24, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 50, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6182.dat"
          , { file = "6182.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Arch"
            , bbox = { min = ( -40, -4, -10 ), max = ( 40, 48, 10 ) }
            , bodyBox = { min = ( -40, 0, -10 ), max = ( 40, 48, 10 ) }
            , connectors =
                [ { kind = Stud, position = ( -30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "6005.dat"
          , { file = "6005.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Arch"
            , bbox = { min = ( -10, 0, -50 ), max = ( 10, 48, 10 ) }
            , bodyBox = { min = ( -10, 0, -50 ), max = ( 10, 48, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 8, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "59900.dat"
          , { file = "59900.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Cone"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AxleHole, position = ( 0, 13, 0 ), axis = ( 0, 1, 0 ), length = 10, primitive = "axl3ho10.dat axl3hol2.dat axl3hol3.dat axl3hol8.dat axl3hol9.dat" }
                , { kind = HollowStudBore, position = ( 0, 4, 0 ), axis = ( 0, 1, 0 ), length = 8, primitive = "cyli r4" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3942c.dat"
          , { file = "3942c.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Cone"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 48, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 48, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 48, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4740.dat"
          , { file = "4740.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Dish"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2654a.dat"
          , { file = "2654a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Dish"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors =
                [ { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud6a.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud6a.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud6a.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud6a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "18674.dat"
          , { file = "18674.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -20 ), max = ( 20, 8, 20 ) }
            , bodyBox = { min = ( -20, 0, -20 ), max = ( 20, 8, 20 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4081b.dat"
          , { file = "4081b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -10, -6, -28 ), max = ( 10, 10, 10 ) }
            , bodyBox = { min = ( -10, -6, -28 ), max = ( 10, 10, 10 ) }
            , connectors =
                [ { kind = HollowStudBore, position = ( 0, 2, -20 ), axis = ( 1, 0, 0 ), length = 8, primitive = "cyli r4" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -4, 2, -20 ), axis = ( -1, 0, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 4, 2, -20 ), axis = ( 1, 0, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2555.dat"
          , { file = "2555.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -10, -10, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, -10, -10 ), max = ( 10, 8, 10 ) }
            , connectors = [ { kind = BarCandidate, position = ( 0, -6, 0 ), axis = ( 0, 0, 1 ), length = 8, primitive = "cyli r4" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "15712.dat"
          , { file = "15712.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Tile"
            , bbox = { min = ( -10, -10, -10 ), max = ( 10, 8, 10 ) }
            , bodyBox = { min = ( -10, -10, -10 ), max = ( 10, 8, 10 ) }
            , connectors = [ { kind = BarCandidate, position = ( 0, -6, 0 ), axis = ( 0, 0, 1 ), length = 8, primitive = "cyli r4" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "63868.dat"
          , { file = "63868.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -5.45, -10 ), max = ( 34.03, 9.45, 10 ) }
            , bodyBox = { min = ( -20, -5.45, -10 ), max = ( 34.03, 9.45, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Clip, position = ( 30, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "clip6.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "15070.dat"
          , { file = "15070.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -10, -4, -18 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -18 ), max = ( 10, 24, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32028.dat"
          , { file = "32028.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -19 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -19 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "33291.dat"
          , { file = "33291.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -12, -4, -12 ), max = ( 12, 8, 12 ) }
            , bodyBox = { min = ( -12, 0, -12 ), max = ( 12, 8, 12 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "24866.dat"
          , { file = "24866.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -9.93, -4, -9.5 ), max = ( 9.93, 8, 10.04 ) }
            , bodyBox = { min = ( -9.93, 0, -9.5 ), max = ( 9.93, 8, 10.04 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32607.dat"
          , { file = "32607.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plant"
            , bbox = { min = ( -10, -4, -25.8 ), max = ( 27.6, 8, 10 ) }
            , bodyBox = { min = ( -10, -3.83, -25.8 ), max = ( 27.6, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32828.dat"
          , { file = "32828.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Microscale"
            , bbox = { min = ( -10, -4, -10 ), max = ( 30, 8, 10 ) }
            , bodyBox = { min = ( -10, -2, -10 ), max = ( 30, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4o.dat" }
                , { kind = BarCandidate, position = ( 19.5, 2, 0 ), axis = ( 1, 0, 0 ), length = 21, primitive = "cyli r4" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3742.dat"
          , { file = "3742.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plant"
            , bbox = { min = ( -11, -4, -11.47 ), max = ( 11, 2, 11.91 ) }
            , bodyBox = { min = ( -11, -4, -11.47 ), max = ( 11, 2, 11.91 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2423.dat"
          , { file = "2423.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plant"
            , bbox = { min = ( -26, -4, -68 ), max = ( 26, 8, 10 ) }
            , bodyBox = { min = ( -26, 0, -68 ), max = ( 26, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -20, 0, -40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -20, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 0, -60 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 20, 0, -40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 20, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2417.dat"
          , { file = "2417.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plant"
            , bbox = { min = ( -48, -4, -68 ), max = ( 48, 8, 48 ) }
            , bodyBox = { min = ( -48, 0, -68 ), max = ( 48, 8, 48 ) }
            , connectors =
                [ { kind = AntiStud, position = ( -40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( -40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 0, 8, -60 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = AntiStud, position = ( 40, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = AntiStud, position = ( 40, 8, 40 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = Stud, position = ( -40, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -40, 0, 20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -40, 0, 40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -20, 0, -40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -20, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( -20, 0, 40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 0, -60 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 20, 0, -40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 20, 0, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 20, 0, 40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 40, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 40, 0, 20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 40, 0, 40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3470.dat"
          , { file = "3470.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plant"
            , bbox = { min = ( -42.82, -135.88, -42.93 ), max = ( 42.82, 8, 42.93 ) }
            , bodyBox = { min = ( -42.82, -135.88, -42.93 ), max = ( 42.82, 8, 42.93 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = BarCandidate, position = ( 0, -127, 0 ), axis = ( 0, 1, 0 ), length = 6, primitive = "cyli r4" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3471.dat"
          , { file = "3471.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plant"
            , bbox = { min = ( -43.95, -151, -44 ), max = ( 43.95, 8, 44 ) }
            , bodyBox = { min = ( -43.95, -151, -44 ), max = ( 43.95, 8, 44 ) }
            , connectors = [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "2877.dat"
          , { file = "2877.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 24, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 24, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3957a.dat"
          , { file = "3957a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Antenna"
            , bbox = { min = ( -8, -88, -8 ), max = ( 8, 8, 8 ) }
            , bodyBox = { min = ( -8, -88, -8 ), max = ( 8, 8, 8 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4a.dat" }
                , { kind = BarCandidate, position = ( 0, -44, 0 ), axis = ( 0, 1, 0 ), length = 80, primitive = "cyli r4" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "43888.dat"
          , { file = "43888.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Brick"
            , bbox = { min = ( -10, -4, -10 ), max = ( 10, 144, 10 ) }
            , bodyBox = { min = ( -10, 0, -10 ), max = ( 10, 144, 10 ) }
            , connectors = [ { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4275b.dat"
          , { file = "4275b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -20, -4, -10 ), max = ( 34, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 34, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = HingeFinger, position = ( 20, 4, 0 ), axis = ( -1, 0, 0 ), length = 0, primitive = "h2.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4276b.dat"
          , { file = "4276b.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Hinge"
            , bbox = { min = ( -20, -4, -10 ), max = ( 34, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 34, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = HingeFinger, position = ( 20, 4, 0 ), axis = ( -1, 0, 0 ), length = 0, primitive = "h1.dat" }
                , { kind = Stud, position = ( -10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                , { kind = Stud, position = ( 10, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "3794b.dat"
          , { file = "3794b.dat"
            , hidden = True
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -10 ), max = ( 20, 8, 10 ) }
            , bodyBox = { min = ( -20, 0, -10 ), max = ( 20, 8, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud3.dat" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "4790.dat"
          , { file = "4790.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Boat"
            , bbox = { min = ( -52, -4, -52 ), max = ( 52, 40, 52 ) }
            , bodyBox = { min = ( -52, 0, -52 ), max = ( 52, 40, 52 ) }
            , connectors =
                [ { kind = BarCandidate, position = ( -40.5, 8, 0 ), axis = ( 1, 0, 0 ), length = 15, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( -28.64, 8, -28.64 ), axis = ( 0.71, 0, 0.71 ), length = 15, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( -28.64, 8, 28.64 ), axis = ( 0.71, 0, -0.71 ), length = 15, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( -17, 8, 0 ), axis = ( 1, 0, 0 ), length = 18, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( -12.02, 8, -12.02 ), axis = ( 0.71, 0, 0.71 ), length = 18, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( -12.02, 8, 12.02 ), axis = ( 0.71, 0, -0.71 ), length = 18, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 0, 8, -40.5 ), axis = ( 0, 0, 1 ), length = 15, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 0, 8, -17 ), axis = ( 0, 0, 1 ), length = 18, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 0, 8, 17 ), axis = ( 0, 0, 1 ), length = 18, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 0, 8, 40.5 ), axis = ( 0, 0, 1 ), length = 15, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 12.02, 8, -12.02 ), axis = ( 0.71, 0, -0.71 ), length = 18, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 12.02, 8, 12.02 ), axis = ( 0.71, 0, 0.71 ), length = 18, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 17, 8, 0 ), axis = ( 1, 0, 0 ), length = 18, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 28.64, 8, -28.64 ), axis = ( 0.71, 0, -0.71 ), length = 15, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 28.64, 8, 28.64 ), axis = ( 0.71, 0, 0.71 ), length = 15, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 40.5, 8, 0 ), axis = ( 1, 0, 0 ), length = 15, primitive = "cyli r4" }
                , { kind = BarCandidate, position = ( 0, 22, 0 ), axis = ( 0, 1, 0 ), length = 36, primitive = "cyli r4" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "48729.dat"
          , { file = "48729.dat"
            , hidden = True
            , movedTo = Just "48729a.dat"
            , category = "Bar"
            , bbox = { min = ( -11, -7.3, -4 ), max = ( 11, 31, 4 ) }
            , bodyBox = { min = ( -11, -7.3, -4 ), max = ( 11, 31, 4 ) }
            , connectors = [ { kind = BarCandidate, position = ( 0, 17.7, 0 ), axis = ( 0, 1, 0 ), length = 22.6, primitive = "cyli r4" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "64644.dat"
          , { file = "64644.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Boat"
            , bbox = { min = ( -8, -4, -8 ), max = ( 8, 40, 8 ) }
            , bodyBox = { min = ( -8, 0, -8 ), max = ( 8, 40, 8 ) }
            , connectors =
                [ { kind = BarCandidate, position = ( 0, 27, 0 ), axis = ( 0, 1, 0 ), length = 14, primitive = "cyli r4" }
                , { kind = HollowStudBore, position = ( 0, 10, 0 ), axis = ( 0, 1, 0 ), length = 16, primitive = "cyli r4" }
                , { kind = Stud, position = ( 0, 0, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "41769.dat"
          , { file = "41769.dat"
            , hidden = True
            , movedTo = Just "41769a.dat"
            , category = "Plate"
            , bbox = { min = ( -20, -4, -40 ), max = ( 20, 8, 40 ) }
            , bodyBox = { min = ( -20, 0, -40 ), max = ( 20, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "1-4stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "2-4stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = [ { position = ( 0, 8, -20 ), faces = [ ( 0, 1 ), ( 1, -1 ), ( 1, 0 ), ( 1, 1 ) ] }, { position = ( 0, 8, 0 ), faces = [ ( -1, -1 ), ( -1, 1 ), ( 0, -1 ), ( 0, 1 ), ( 1, -1 ), ( 1, 0 ), ( 1, 1 ) ] } ]
            , unresolved = []
            }
          )
        , ( "41770.dat"
          , { file = "41770.dat"
            , hidden = True
            , movedTo = Just "41770a.dat"
            , category = "Plate"
            , bbox = { min = ( -20, -4, -40 ), max = ( 20, 8, 40 ) }
            , bodyBox = { min = ( -20, 0, -40 ), max = ( 20, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "1-4stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "2-4stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = [ { position = ( 0, 8, -20 ), faces = [ ( -1, -1 ), ( -1, 0 ), ( -1, 1 ), ( 0, 1 ) ] }, { position = ( 0, 8, 0 ), faces = [ ( -1, -1 ), ( -1, 0 ), ( -1, 1 ), ( 0, -1 ), ( 0, 1 ), ( 1, -1 ), ( 1, 1 ) ] } ]
            , unresolved = []
            }
          )
        , ( "13547.dat"
          , { file = "13547.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Slope"
            , bbox = { min = ( -10, -4, -70 ), max = ( 10, 24, 10 ) }
            , bodyBox = { min = ( -10, 0, -70 ), max = ( 10, 24, 10 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 2.72, -60 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2s.dat" }
                , { kind = AntiStud, position = ( 0, 13, -40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2s.dat" }
                , { kind = HollowStudBore, position = ( 0, 6.5, -40 ), axis = ( 0, 1, 0 ), length = 13, primitive = "cyli r4" }
                , { kind = Stud, position = ( 0, 0, -60 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 0, -40 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud2a.dat" }
                , { kind = Stud, position = ( 0, 8, -20 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 0, 8, 0 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "48729a.dat"
          , { file = "48729a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Bar"
            , bbox = { min = ( -11, -7.3, -4 ), max = ( 11, 31, 4 ) }
            , bodyBox = { min = ( -11, -7.3, -4 ), max = ( 11, 31, 4 ) }
            , connectors = [ { kind = BarCandidate, position = ( 0, 17.7, 0 ), axis = ( 0, 1, 0 ), length = 22.6, primitive = "cyli r4" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "41769a.dat"
          , { file = "41769a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -40 ), max = ( 20, 8, 40 ) }
            , bodyBox = { min = ( -20, 0, -40 ), max = ( 20, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "1-4stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "2-4stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( 10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( 10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = [ { position = ( 0, 8, -20 ), faces = [ ( 0, 1 ), ( 1, -1 ), ( 1, 0 ), ( 1, 1 ) ] }, { position = ( 0, 8, 0 ), faces = [ ( -1, -1 ), ( -1, 1 ), ( 0, -1 ), ( 0, 1 ), ( 1, -1 ), ( 1, 0 ), ( 1, 1 ) ] } ]
            , unresolved = []
            }
          )
        , ( "41770a.dat"
          , { file = "41770a.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Plate"
            , bbox = { min = ( -20, -4, -40 ), max = ( 20, 8, 40 ) }
            , bodyBox = { min = ( -20, 0, -40 ), max = ( 20, 8, 40 ) }
            , connectors =
                [ { kind = AntiStud, position = ( 0, 8, -20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "1-4stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 0 ), axis = ( 0, 1, 0 ), length = 0, primitive = "2-4stud4.dat" }
                , { kind = AntiStud, position = ( 0, 8, 20 ), axis = ( 0, 1, 0 ), length = 0, primitive = "stud4.dat" }
                , { kind = Stud, position = ( -10, 0, -30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, -10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 10 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                , { kind = Stud, position = ( -10, 0, 30 ), axis = ( 0, -1, 0 ), length = 0, primitive = "stud.dat" }
                ]
            , gearTeeth = []
            , partialTubes = [ { position = ( 0, 8, -20 ), faces = [ ( -1, -1 ), ( -1, 0 ), ( -1, 1 ), ( 0, 1 ) ] }, { position = ( 0, 8, 0 ), faces = [ ( -1, -1 ), ( -1, 0 ), ( -1, 1 ), ( 0, -1 ), ( 0, 1 ), ( 1, -1 ), ( 1, 1 ) ] } ]
            , unresolved = []
            }
          )
        , ( "94925.dat"
          , { file = "94925.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -21.64, -21.64, -10 ), max = ( 21.64, 21.64, 10 ) }
            , bodyBox = { min = ( -21.64, -21.64, -10 ), max = ( 21.64, 21.64, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" } ]
            , gearTeeth = [ { primitive = "tooth16.dat", count = 16 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32498.dat"
          , { file = "32498.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -47, -47, -10 ), max = ( 47, 47, 10 ) }
            , bodyBox = { min = ( -47, -47, -10 ), max = ( 47, 47, 10 ) }
            , connectors =
                [ { kind = AxleHole, position = ( 0, -20, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" }
                , { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" }
                , { kind = AxleHole, position = ( 0, 20, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" }
                , { kind = PinHole, position = ( -20, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                , { kind = PinHole, position = ( 20, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "peghole.dat" }
                ]
            , gearTeeth = [ { primitive = "toothb12.dat", count = 36 } ]
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "32072.dat"
          , { file = "32072.dat"
            , hidden = False
            , movedTo = Nothing
            , category = "Technic"
            , bbox = { min = ( -30, -30, -10 ), max = ( 30, 30, 10 ) }
            , bodyBox = { min = ( -30, -30, -10 ), max = ( 30, 30, 10 ) }
            , connectors = [ { kind = AxleHole, position = ( 0, 0, 0 ), axis = ( 0, 0, 1 ), length = 20, primitive = "axlehol5.dat" } ]
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        , ( "50945.dat"
          , { file = "50945.dat"
            , hidden = True
            , movedTo = Nothing
            , category = "Vehicle"
            , bbox = { min = ( -19, -19, -8 ), max = ( 19, 19, 8 ) }
            , bodyBox = { min = ( -19, -19, -8 ), max = ( 19, 19, 8 ) }
            , connectors = []
            , gearTeeth = []
            , partialTubes = []
            , unresolved = []
            }
          )
        ]
