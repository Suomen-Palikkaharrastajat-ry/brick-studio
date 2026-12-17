module LDraw.KnownMismatches exposing (baseline)

{-| Known disagreements between Connectivity.knownCatalogPart and the curated
parts' real geometry (see CuratedGeometryTest), kept so the suite stays green
until the connection-points review fixes them. Remove an entry when it is fixed;
the test fails on entries that no longer occur. By-design mismatches are not
here but in CuratedGeometryTest.allowList, per (part, issue) with a reason.
-}


{-| "part | issue | evidence" lines, as CuratedGeometryTest reports them. Empty
since P4 (the last rows were the hinge clip counts and 2430's swivel pin).
-}
baseline : List String
baseline =
    []
