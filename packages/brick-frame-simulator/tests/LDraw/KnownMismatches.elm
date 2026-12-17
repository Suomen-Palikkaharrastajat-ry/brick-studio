module LDraw.KnownMismatches exposing (baseline)

{-| Known disagreements between Connectivity.knownCatalogPart and the curated
parts' real geometry (see CuratedGeometryTest), kept so the suite stays green
until the connection-points review fixes them. Remove an entry when it is fixed;
the test fails on entries that no longer occur. By-design mismatches are not
here but in CuratedGeometryTest.allowList, per (part, issue) with a reason.
-}


{-| "part | issue | evidence" lines, as CuratedGeometryTest reports them. After
P2b only the rotational items of P4 are left (hinge clip counts, 2430's swivel pin).
-}
baseline : List String
baseline =
    [ "2430.dat | pin missing | (0,6,0) axis (0,1,0) len 4"
    , "4275b.dat | clip count | geometry 1, table 0"
    , "4276b.dat | clip count | geometry 1, table 0"
    , "44301a.dat | clip count | geometry 1, table 0"
    , "44302a.dat | clip count | geometry 2, table 0"
    , "44568.dat | clip count | geometry 2, table 0"
    , "44570.dat | clip count | geometry 4, table 0"
    ]
