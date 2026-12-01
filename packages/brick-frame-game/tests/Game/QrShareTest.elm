module Game.QrShareTest exposing (suite)

{-| Unit tests for `Game.QrShare`.
-}

import Expect
import Game.QrShare as QrShare exposing (QrCode(..), ScanConfig, ScanRejection(..))
import QRCode
import Test exposing (Test, describe, test)


sailsScan : ScanConfig
sailsScan =
    { otherGameHosts = [ ( "pienajot.", "racer" ) ] }


racerScan : ScanConfig
racerScan =
    { otherGameHosts = [ ( "ohoi.", "sails" ) ] }


suite : Test
suite =
    describe "Game.QrShare"
        [ test "shareUrl replaces existing hash and falls back to defaultBase" <|
            \_ ->
                Expect.all
                    [ \_ ->
                        QrShare.shareUrl "https://ohoi.palikkaharrastajat.fi/" "https://ohoi.palikkaharrastajat.fi/#map=x&b/old" "#b/new"
                            |> Expect.equal "https://ohoi.palikkaharrastajat.fi/#b/new"
                    , \_ ->
                        QrShare.shareUrl "https://pienajot.palikkaharrastajat.fi/" "" "#b/abc"
                            |> Expect.equal "https://pienajot.palikkaharrastajat.fi/#b/abc"
                    ]
                    ()
        , test "qrCode enforces maxQrLength" <|
            \_ ->
                let
                    prefix : String
                    prefix =
                        "https://ohoi.palikkaharrastajat.fi/#b/"

                    atLimit : String
                    atLimit =
                        prefix ++ String.repeat (QrShare.maxQrLength - String.length prefix) "q"
                in
                Expect.all
                    [ \_ ->
                        case QrShare.qrCode atLimit of
                            QrReady code ->
                                QRCode.version code |> Expect.atMost 25

                            TooLong _ ->
                                Expect.fail "expected QR code at maxQrLength"
                    , \_ ->
                        QrShare.qrCode (atLimit ++ "q")
                            |> Expect.equal (TooLong (QrShare.maxQrLength + 1))
                    ]
                    ()
        , test "parseScanned filters foreign game links, play links, and room invites" <|
            \_ ->
                Expect.all
                    [ \_ ->
                        QrShare.parseScanned sailsScan "https://pienajot.palikkaharrastajat.fi/#b/abc"
                            |> Expect.equal (Err (OtherGameLink "racer"))
                    , \_ ->
                        QrShare.parseScanned racerScan "https://ohoi.palikkaharrastajat.fi/#b/abc"
                            |> Expect.equal (Err (OtherGameLink "sails"))
                    , \_ ->
                        QrShare.parseScanned racerScan "https://rakenna.palikkaharrastajat.fi/#b/abc"
                            |> Expect.equal (Err PlayLink)
                    , \_ ->
                        QrShare.parseScanned racerScan "#/play/ROOM1/b/abc"
                            |> Expect.equal (Err PlayLink)
                    , \_ ->
                        QrShare.parseScanned racerScan "https://pienajot.palikkaharrastajat.fi/#room=ABCD"
                            |> Expect.equal (Err RoomLink)
                    , \_ ->
                        QrShare.parseScanned racerScan "https://pienajot.palikkaharrastajat.fi/#map=desert-1&b/abc_-09"
                            |> Expect.equal (Ok "#b/abc_-09")
                    ]
                    ()
        ]
