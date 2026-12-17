module LDraw.KnownMismatches exposing (baseline)

{-| Known disagreements between Connectivity.knownCatalogPart and the curated
parts' real geometry (see CuratedGeometryTest), kept so the suite stays green
until the connection-points review fixes them. Remove an entry when it is fixed;
the test fails on entries that no longer occur. By-design mismatches are not
here but in CuratedGeometryTest.allowList, per (part, issue) with a reason.
-}


{-| "part | issue | evidence" lines, as CuratedGeometryTest reports them.
-}
baseline : List String
baseline =
    [ "1846.dat | anti-stud not next to a tube | (0,32,0); (-30,40,0); (30,40,0); (-30,40,-40); (30,40,-40)"
    , "1846.dat | box differs | table (-40,-4,-10) .. (40,32,10), geometry (-40,-4,-50) .. (40,40,10)"
    , "2423.dat | anti-stud not next to a tube | (0,8,-60)"
    , "2430.dat | pin missing | (0,6,0) axis (0,1,0) len 4"
    , "3641.dat | box differs | table (-18,-18,-4) .. (18,18,4), geometry (-18,-18,-8) .. (18,18,8)"
    , "3829c01.dat | anti-stud not next to a tube | (0,8,0)"
    , "4079.dat | box differs | table (-20,-40,-20) .. (20,8,20), geometry (-20,-40,-20) .. (20,8,25)"
    , "42610.dat | box differs | table (-20,-20,-7) .. (20,20,7), geometry (-14,-14,-10) .. (14,14,10)"
    , "4275b.dat | clip count | geometry 1, table 0"
    , "4276b.dat | clip count | geometry 1, table 0"
    , "44301a.dat | clip count | geometry 1, table 0"
    , "44302a.dat | clip count | geometry 2, table 0"
    , "44309.dat | box differs | table (-54,-54,-17) .. (54,54,17), geometry (-54,-54,-27) .. (54,54,27)"
    , "44568.dat | anti-stud not next to a tube | (-30,8,0); (30,8,0)"
    , "44568.dat | clip count | geometry 2, table 0"
    , "44570.dat | anti-stud not next to a tube | (-30,8,10); (-10,8,10); (10,8,10); (30,8,10)"
    , "44570.dat | clip count | geometry 4, table 0"
    , "4624.dat | box differs | table (-16,-16,-5) .. (16,16,5), geometry (-10,-10,-8) .. (10,10,8)"
    , "50745.dat | anti-stud not next to a tube | (-30,24,10); (30,24,10)"
    , "50745.dat | box differs | table (-40,-4,0) .. (40,24,20), geometry (-40,-8,-28) .. (40,40,20)"
    , "50745.dat | stud extra | (-30,0,10); (30,0,10)"
    , "50745.dat | stud missing | (-10,0,-10); (10,0,-10)"
    , "50951.dat | box differs | table (-19,-19,-6) .. (19,19,6), geometry (-19,-19,-8) .. (19,19,8)"
    , "55981.dat | box differs | table (-34,-34,-10.5) .. (34,34,10.5), geometry (-21,-21,-20) .. (21,21,20)"
    , "55982.dat | axle hole extra | (0,0,-10.5) n (0,0,-1)"
    , "55982.dat | box differs | table (-34,-34,-10.5) .. (34,34,10.5), geometry (-21,-21,-17) .. (21,21,20)"
    , "56145.dat | axle hole extra | (0,0,19) n (0,0,1)"
    , "56145.dat | box differs | table (-44,-44,-19) .. (44,44,19), geometry (-38,-38,-25) .. (38,38,25)"
    , "56890.dat | box differs | table (-30,-30,-6.2) .. (30,30,6.3), geometry (-30,-30,-14) .. (30,30,14)"
    , "56891.dat | box differs | table (-37,-37,-10) .. (37,37,10), geometry (-46,-46,-28) .. (46,46,17)"
    , "6014b.dat | box differs | table (-24,-24,-6.7) .. (24,24,6.8), geometry (-13,-13,-20) .. (13,13,8)"
    , "6014b.dat | pin hole extra | (0,0,-6.7) n (0,0,1)"
    , "6014b.dat | pin hole missing | (0,0,4.3) axis (0,0,1) len 7.5"
    , "6015.dat | box differs | table (-24.8,-24.8,-6.2) .. (24.8,24.8,6.3), geometry (-25,-25,-14) .. (25,25,14)"
    , "60176.dat | axle hole missing | (0,0,20) axis (0,1,0) len 20"
    , "92338-f1.dat | clip count | geometry 0, table 2"
    , "92338-f1.dat | stud missing | (0,0,0); (0,0,100)"
    , "92338-f2.dat | clip count | geometry 0, table 2"
    , "92338-f2.dat | stud missing | (0,0,0); (0,0,100)"
    ]
