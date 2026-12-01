module Game.RoomTest exposing (suite)

{-| Unit tests for `Game.Room`.
-}

import Expect
import Game.QrShare as QrShare
import Game.Room as Room
import Test exposing (Test, describe, test)


sailsHosts : List String
sailsHosts =
    [ "ohoi.palikkaharrastajat.fi", "localhost" ]


sailsScan : QrShare.ScanConfig
sailsScan =
    { otherGameHosts = [ ( "pienajot.", "racer" ) ] }


suite : Test
suite =
    describe "Game.Room"
        [ test "accepts own-host room links and bare room codes" <|
            \_ ->
                Expect.all
                    [ \_ -> Room.scannedRoomCode sailsHosts sailsScan "https://ohoi.palikkaharrastajat.fi/#room=abcd" |> Expect.equal (Just "ABCD")
                    , \_ -> Room.scannedRoomCode sailsHosts sailsScan "http://localhost:8181/#join=qwer42" |> Expect.equal (Just "QWER42")
                    , \_ -> Room.scannedRoomCode sailsHosts sailsScan "room7" |> Expect.equal (Just "ROOM7")
                    , \_ -> Room.scannedRoomCode sailsHosts sailsScan "#room=ABCD" |> Expect.equal (Just "ABCD")
                    ]
                    ()
        , test "rejects foreign games, userinfo tricks, and build links" <|
            \_ ->
                Expect.all
                    [ \_ -> Room.scannedRoomCode sailsHosts sailsScan "https://pienajot.palikkaharrastajat.fi/#room=ABCD" |> Expect.equal Nothing
                    , \_ -> Room.scannedRoomCode sailsHosts sailsScan "https://rakenna.palikkaharrastajat.fi/#room=ABCD" |> Expect.equal Nothing
                    , \_ -> Room.scannedRoomCode sailsHosts sailsScan "https://ohoi.palikkaharrastajat.fi:1@pienajot.palikkaharrastajat.fi/#room=ABCD" |> Expect.equal Nothing
                    , \_ -> Room.scannedRoomCode sailsHosts sailsScan "https://ohoi.palikkaharrastajat.fi/#b/abc&room=ABCD" |> Expect.equal Nothing
                    , \_ -> Room.scannedRoomCode sailsHosts sailsScan "AB" |> Expect.equal Nothing
                    ]
                    ()
        ]
