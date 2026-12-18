module LDraw.MovedPartsTest exposing (suite)

{-| Guard for the part name aliases (LDraw.MovedParts, generated from brick-catalog
by `make curated-parts`) and the lookups that follow them,
Connectivity.knownCatalogPart and Connectivity.canonicalPart.
-}

import Dict
import Expect
import LDraw.Connectivity as Connectivity exposing (PartConnectivity)
import LDraw.CuratedParts as CuratedParts
import LDraw.MovedParts as MovedParts
import LDraw.PartGeometryFacts as Facts
import Math.Vector3 as Vec3
import Test exposing (Test, describe, test)


{-| Every curated part file (visible, hidden or moved), lower-case without ".dat".
-}
curatedKeys : List String
curatedKeys =
    Dict.keys Facts.facts |> List.map (\file -> String.toLower (String.replace ".dat" "" file))


{-| A comparable form of a layout, without its `part` field.
-}
layout : PartConnectivity -> ( List String, List String )
layout conn =
    let
        v p =
            Debug.toString (Vec3.toRecord p)
    in
    ( List.map (\c -> String.join " " [ String.fromInt c.id, Debug.toString c.connType, v c.localPosition, v c.normal, v c.tangent ]) conn.connections
    , List.map (\b -> v b.min ++ " " ++ v b.max) conn.boundingBoxes
    )


suite : Test
suite =
    describe "LDraw.MovedParts"
        [ test "chains are followed: no alias target is itself an alias" <|
            \_ ->
                Dict.values MovedParts.aliases
                    |> List.filter (\target -> Dict.member target MovedParts.aliases)
                    |> Expect.equal []
        , test "4265c follows 32123 to 32123a" <|
            \_ ->
                Expect.equal (Just "32123a") (Dict.get "4265c" MovedParts.aliases)
        , test "every alias target is a visible curated part with a table entry" <|
            \_ ->
                Dict.values MovedParts.aliases
                    |> List.filter
                        (\target ->
                            not (List.member (target ++ ".dat") CuratedParts.visibleFiles)
                                || Connectivity.knownCatalogEntry target
                                == Nothing
                        )
                    |> Expect.equal []
        , test "every alias name is a curated hidden stub, a brick-catalog legacy name or an uncurated LDraw name" <|
            \_ ->
                Dict.keys MovedParts.aliases
                    |> List.filter
                        (\name ->
                            List.member (name ++ ".dat") CuratedParts.visibleFiles
                                || (List.member name curatedKeys
                                        && (Dict.get (name ++ ".dat") Facts.facts |> Maybe.map .hidden)
                                        /= Just True
                                   )
                        )
                    |> Expect.equal []
        , test "every brick-catalog legacy name is an alias" <|
            \_ ->
                CuratedParts.legacyNames
                    |> List.map Tuple.first
                    |> List.filter (\name -> not (Dict.member name MovedParts.aliases))
                    |> Expect.equal []
        , test "a moved name's own table entry differs from its target's (else delete it: the alias resolves it)" <|
            \_ ->
                Dict.toList MovedParts.aliases
                    |> List.filterMap
                        (\( name, target ) ->
                            Maybe.map2 (\own other -> ( name, layout own == layout other ))
                                (Connectivity.knownCatalogEntry name)
                                (Connectivity.knownCatalogEntry target)
                        )
                    |> List.filter Tuple.second
                    |> List.map Tuple.first
                    |> Expect.equal []
        , test "knownCatalogPart follows an alias and names the requested file" <|
            \_ ->
                Expect.all
                    [ \_ ->
                        Connectivity.knownCatalogPart "4275.dat"
                            |> Maybe.map layout
                            |> Expect.equal (Connectivity.knownCatalogPart "4275b.dat" |> Maybe.map layout)
                    , \_ ->
                        Connectivity.knownCatalogPart "4275.dat"
                            |> Maybe.map .part
                            |> Expect.equal (Just "4275.dat")
                    , \_ -> Expect.equal Nothing (Connectivity.knownCatalogEntry "4275.dat")
                    , \_ ->
                        Connectivity.knownCatalogPart "parts\\3005B.DAT"
                            |> Maybe.map .part
                            |> Expect.equal (Just "3005b.dat")
                    ]
                    ()
        , test "every alias resolves in knownCatalogPart" <|
            \_ ->
                Dict.keys MovedParts.aliases
                    |> List.filter (\name -> Connectivity.knownCatalogPart (name ++ ".dat") == Nothing)
                    |> Expect.equal []
        , test "canonicalPart normalises the name and follows aliases" <|
            \_ ->
                List.map Connectivity.canonicalPart [ "4265c.dat", "Parts\\3648.DAT", "parts/3001.dat", "3794", "3004b.dat", "3040.dat" ]
                    |> Expect.equal [ "32123a", "3648b", "3001", "3794a", "3004", "3040b" ]
        ]
