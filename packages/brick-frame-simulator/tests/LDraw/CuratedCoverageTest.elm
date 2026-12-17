module LDraw.CuratedCoverageTest exposing (suite)

{-| Guard: every part Brick Play's search can reach (the visible curated parts in
LDraw.CuratedParts, generated from brick-catalog by `make curated-parts`) has a
hand-made Connectivity.knownCatalogPart entry. Without one a part falls back to
primitive extraction: no connections for parts without connector primitives, the
default 1 x 1 brick box for drags and ground rest, anti-studs at tube positions
and false axle holes from drawing primitives.

The reverse direction is checked too: every key of the table
(Connectivity.knownCatalogKeys) is a curated part (visible, hidden or moved,
as listed in LDraw.PartGeometryFacts) or a reasoned `legacyEntries` entry, and
every entry's `part` field names its own key.

-}

import Dict exposing (Dict)
import Expect
import LDraw.Connectivity exposing (BoundingBox3D, knownCatalogKeys, knownCatalogPart)
import LDraw.CuratedParts as CuratedParts
import LDraw.PartGeometryFacts as Facts
import Math.Vector3 as Vec3 exposing (vec3)
import Test exposing (Test, describe, test)


{-| Visible parts that keep the primitive fallback on purpose, with the reason.
-}
allowList : Dict String String
allowList =
    Dict.fromList
        [ ( "125c01.dat", "boat hull: too irregular for a hand-made box; the fallback is acceptable" )
        , ( "13547.dat", "pending chunk review (connection-points review chunk 2)" )
        , ( "2417.dat", "pending chunk review (connection-points review chunk 5)" )
        , ( "3470.dat", "pending chunk review (connection-points review chunk 5)" )
        , ( "3471.dat", "pending chunk review (connection-points review chunk 5)" )
        , ( "30104k01.dat", "pending chunk review (connection-points review chunk 4)" )
        , ( "30104k02.dat", "pending chunk review (connection-points review chunk 4)" )
        , ( "41769a.dat", "pending chunk review (connection-points review chunk 2)" )
        , ( "41770a.dat", "pending chunk review (connection-points review chunk 2)" )
        , ( "4790.dat", "pending chunk review (connection-points review chunk 5)" )
        , ( "48729a.dat", "pending chunk review (connection-points review chunk 4)" )
        , ( "64644.dat", "pending chunk review (connection-points review chunk 5)" )
        ]


{-| Table keys that are not curated parts, with the reason they are kept.
-}
legacyEntries : Dict String String
legacyEntries =
    Dict.fromList
        [ ( "3003b", "not in the curated catalog (no LDraw file found); kept for old saves (decision D1, investigated in P2b)" )
        , ( "3004b", "not in the curated catalog (no LDraw file found); kept for old saves; brick-sails Ingest lists it (decision D1, investigated in P2b)" )
        , ( "3005b", "not in the curated catalog (no LDraw file found); kept for old saves; brick-sails Ingest lists it (decision D1, investigated in P2b)" )
        , ( "50945", "not in the curated catalog; a copy of 50951; kept for old saves (decision D1, investigated in P2b)" )
        , ( "32072", "knob wheel: to be curated in brick-catalog (decision D2, P2b)" )
        , ( "32498", "gear 36 tooth double bevel: to be curated in brick-catalog (decision D2, P2b)" )
        , ( "94925", "gear 16 tooth reinforced: to be curated in brick-catalog (decision D2, P2b)" )
        , ( "3794", "legacy name of the jumper plate 3794a/3794b; becomes an alias in P3" )
        , ( "3829", "legacy name of the steering wheel 3829c01; becomes an alias in P3" )
        , ( "6014", "legacy name of the rim 6014b; becomes an alias in P3" )
        ]


{-| Table keys whose entry's `part` field names another file, to fix in the
connection-points review (32123/32123a in P2a, 3829 in P2b).
-}
knownKeyMismatches : List String
knownKeyMismatches =
    [ "32123", "32123a", "3829" ]


{-| The table keys whose entry's `part` field is not the key's own file.
-}
keyMismatches : List String
keyMismatches =
    knownCatalogKeys
        |> List.filter
            (\key ->
                case knownCatalogPart (key ++ ".dat") of
                    Just conn ->
                        conn.part /= key ++ ".dat"

                    Nothing ->
                        False
            )


{-| Every curated part file (visible, hidden or moved), lower-case without ".dat".
-}
curatedKeys : List String
curatedKeys =
    Dict.keys Facts.facts |> List.map (\file -> String.toLower (String.replace ".dat" "" file))


{-| Parts modelled without connection points and without boxes, so Health skips
them (glass sits inside its window frame's box). Hidden in the catalog; kept for
old models.
-}
decorWithoutBox : List String
decorWithoutBox =
    [ "60601.dat", "60602.dat" ]


{-| The box `inferBounds []` gives a part without connector primitives.
-}
defaultBox : BoundingBox3D
defaultBox =
    { min = vec3 -10 -4 -10, max = vec3 10 24 10 }


sameBox : BoundingBox3D -> BoundingBox3D -> Bool
sameBox a b =
    Vec3.distance a.min b.min < 0.01 && Vec3.distance a.max b.max < 0.01


suite : Test
suite =
    describe "LDraw.CuratedCoverage"
        [ test "every visible curated part has a knownCatalogPart entry or an allow-list reason" <|
            \_ ->
                CuratedParts.visibleFiles
                    |> List.filter (\file -> knownCatalogPart file == Nothing && not (Dict.member file allowList))
                    |> Expect.equal []
        , test "every allow-listed part is still visible and still unmodelled" <|
            \_ ->
                Dict.keys allowList
                    |> List.filter (\file -> not (List.member file CuratedParts.visibleFiles) || knownCatalogPart file /= Nothing)
                    |> Expect.equal []
        , test "the curated list is not empty and has no duplicates" <|
            \_ ->
                let
                    files =
                        CuratedParts.visibleFiles
                in
                Expect.all
                    [ \_ -> Expect.atLeast 200 (List.length files)
                    , \_ -> Expect.equal (List.length files) (Dict.size (Dict.fromList (List.map (\f -> ( f, () )) files)))
                    ]
                    ()
        , test "visible decor entries (no connections) have a measured, non-default box" <|
            \_ ->
                CuratedParts.visibleFiles
                    |> List.filterMap
                        (\file ->
                            case knownCatalogPart file of
                                Just conn ->
                                    if List.isEmpty conn.connections then
                                        case conn.boundingBoxes of
                                            first :: _ ->
                                                if sameBox first defaultBox then
                                                    Just (file ++ ": default box")

                                                else
                                                    Nothing

                                            [] ->
                                                if List.member file decorWithoutBox then
                                                    Nothing

                                                else
                                                    Just (file ++ ": no box")

                                    else
                                        Nothing

                                Nothing ->
                                    Nothing
                        )
                    |> Expect.equal []
        , test "every table key resolves and is listed once" <|
            \_ ->
                Expect.all
                    [ \_ -> knownCatalogKeys |> List.filter (\key -> knownCatalogPart (key ++ ".dat") == Nothing) |> Expect.equal []
                    , \_ -> Expect.equal (List.length knownCatalogKeys) (Dict.size (Dict.fromList (List.map (\k -> ( k, () )) knownCatalogKeys)))
                    ]
                    ()
        , test "every curated part with a table entry is listed in knownCatalogKeys" <|
            \_ ->
                curatedKeys
                    |> List.filter (\key -> knownCatalogPart (key ++ ".dat") /= Nothing && not (List.member key knownCatalogKeys))
                    |> Expect.equal []
        , test "every table key is a curated part or a reasoned legacy entry" <|
            \_ ->
                knownCatalogKeys
                    |> List.filter (\key -> not (List.member key curatedKeys) && not (Dict.member key legacyEntries))
                    |> Expect.equal []
        , test "every legacy entry is still a table key and still not curated" <|
            \_ ->
                Dict.keys legacyEntries
                    |> List.filter (\key -> not (List.member key knownCatalogKeys) || List.member key curatedKeys)
                    |> Expect.equal []
        , test "every table entry's part field names its own key, beyond the known mismatches" <|
            \_ ->
                Expect.equal (List.sort knownKeyMismatches) (List.sort keyMismatches)
        , test "glass decor entries have no connections and no boxes (Health skips them)" <|
            \_ ->
                decorWithoutBox
                    |> List.map (\file -> knownCatalogPart file |> Maybe.map (\c -> ( c.connections, c.boundingBoxes )))
                    |> Expect.equal [ Just ( [], [] ), Just ( [], [] ) ]
        ]
