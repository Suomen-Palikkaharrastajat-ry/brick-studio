module LDraw.MovedParts exposing (aliasList, aliases)

{-| Part name aliases: an old or moved LDraw name (lower-case, without ".dat")
and the current part it stands for, with chains followed. They are brick-catalog's
hidden `movedTo` stubs, its legacy part names (`like`), and a few LDraw moves
and part aliases the catalog does not list (kept in
scripts/generate-curated-parts.mjs). Connectivity.knownCatalogPart and
Connectivity.canonicalPart follow them.

Generated from curated-parts.json at brick-catalog 4891685 (2026-12-17).
Do not edit by hand: run `make curated-parts`.

-}

import Dict exposing (Dict)


{-| 30 aliases as ( name, target, reason ), in source order.
-}
aliasList : List ( String, String, String )
aliasList =
    [ ( "3023", "3023b", "brick-catalog: moved to 3023b.dat" )
    , ( "3040", "3040b", "brick-catalog: moved to 3040b.dat" )
    , ( "3070", "3070a", "brick-catalog: moved to 3070a.dat" )
    , ( "3069", "3069b", "brick-catalog: moved to 3069b.dat" )
    , ( "3068", "3068b", "brick-catalog: moved to 3068b.dat" )
    , ( "3648", "3648b", "brick-catalog: moved to 3648b.dat" )
    , ( "3062", "3062b", "brick-catalog: moved to 3062b.dat" )
    , ( "32198", "32198a", "brick-catalog: moved to 32198a.dat" )
    , ( "32556", "32556a", "brick-catalog: moved to 32556a.dat" )
    , ( "3650", "3650c", "brick-catalog: moved to 3650c.dat" )
    , ( "4073", "6141", "brick-catalog: moved to 6141.dat" )
    , ( "4085", "4085c", "brick-catalog: moved to 4085c.dat" )
    , ( "4185", "4185a", "brick-catalog: moved to 4185a.dat" )
    , ( "4265c", "32123a", "brick-catalog: moved to 32123.dat" )
    , ( "32123", "32123a", "brick-catalog: moved to 32123a.dat" )
    , ( "4275", "4275b", "brick-catalog: moved to 4275b.dat" )
    , ( "4276", "4276b", "brick-catalog: moved to 4276b.dat" )
    , ( "44301", "44301a", "brick-catalog: moved to 44301a.dat" )
    , ( "44302", "44302a", "brick-catalog: moved to 44302a.dat" )
    , ( "2412", "2412a", "brick-catalog: moved to 2412a.dat" )
    , ( "48729", "48729a", "brick-catalog: moved to 48729a.dat" )
    , ( "41769", "41769a", "brick-catalog: moved to 41769a.dat" )
    , ( "41770", "41770a", "brick-catalog: moved to 41770a.dat" )
    , ( "3003b", "3003", "brick-catalog legacy name, like 3003.dat" )
    , ( "3004b", "3004", "brick-catalog legacy name, like 3004.dat" )
    , ( "3005b", "3005", "brick-catalog legacy name, like 3005.dat" )
    , ( "3794", "3794a", "LDraw ~Moved to 3794a (stub not curated)" )
    , ( "3829", "3829c01", "LDraw ~Moved to 3829c01 (stub not curated)" )
    , ( "6014", "6014b", "LDraw ~Moved to 6014a (not curated): the same rim with a round r4 wheel-pin hole (z -1..8) instead of 6014b's notched one (z 0.5..8); both hold the same wheel pins" )
    , ( "50945", "50951", "LDraw Part Alias of 50951 (a single reference to it); curated hidden without movedTo" )
    ]


{-| Alias name to its final target.
-}
aliases : Dict String String
aliases =
    Dict.fromList (List.map (\( name, target, _ ) -> ( name, target )) aliasList)
