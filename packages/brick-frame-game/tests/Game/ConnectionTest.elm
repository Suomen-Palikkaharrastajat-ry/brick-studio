module Game.ConnectionTest exposing (suite)

{-| Unit tests for `Game.Multiplayer.decodeConnection` and the room state
decoder it must leave alone.
-}

import Expect
import Game.Multiplayer as Multiplayer exposing (ConnectionState(..), RoleChange(..))
import Game.MultiplayerUI as MultiplayerUI
import Game.Ports as Ports
import Game.XboxHints exposing (Button(..))
import Html.Attributes as Attr
import Json.Decode as Decode
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector


hostLostJson : String
hostLostJson =
    """
    { "roomId": "ROOMA", "role": "player", "state": "host_lost", "hostSlot": 1,
      "hostName": "Host", "deadlineMs": 1015000,
      "seats": [ { "slot": 1, "name": "Host", "connected": false },
                 { "slot": 2, "name": "G1", "connected": true } ],
      "change": "", "changeName": "" }
    """


roomJson : String
roomJson =
    """
    { "roomId": "ROOMA", "courseId": "quarry", "role": "host", "mySlot": 2,
      "status": "in_race", "countdown": 0, "maxPlayers": 4, "hostSlot": 2,
      "hostPlayerId": "abc", "events": [],
      "players": [ { "slot": 2, "id": "abc", "playerId": "abc", "connected": true,
                     "name": "G1", "position": [0,0,0], "rotation": [0,0,0],
                     "speed": 0, "progress": 0.5, "finished": false } ] }
    """


emptyConn : Multiplayer.Connection
emptyConn =
    Multiplayer.emptyConnection


suite : Test
suite =
    describe "Game.Multiplayer.Connection"
        [ test "decodes a lost host with its deadline and seats" <|
            \_ ->
                case Decode.decodeString Multiplayer.decodeConnection hostLostJson of
                    Ok c ->
                        Expect.all
                            [ \_ -> c.state |> Expect.equal HostLost
                            , \_ -> c.deadlineMs |> Expect.equal (Just 1015000)
                            , \_ -> Multiplayer.seatConnected c 1 |> Expect.equal False
                            , \_ -> Multiplayer.seatConnected c 2 |> Expect.equal True
                            , \_ -> Multiplayer.seatConnected c 3 |> Expect.equal True
                            , \_ -> Multiplayer.connectionSecondsLeft 1000001 c |> Expect.equal (Just 15)
                            , \_ -> Multiplayer.connectionSecondsLeft 1020000 c |> Expect.equal (Just 0)
                            , \_ -> c.change |> Expect.equal NoChange
                            ]
                            ()

                    Err err ->
                        Expect.fail (Decode.errorToString err)
        , test "decodes a change of host and fills in what is missing" <|
            \_ ->
                Decode.decodeString Multiplayer.decodeConnection """{ "state": "connected", "change": "host_changed", "changeName": "G2", "deadlineMs": null }"""
                    |> Result.map (\c -> ( c.state, c.change, ( c.changeName, c.hostSlot, c.deadlineMs ) ))
                    |> Expect.equal (Ok ( Connected, HostChanged, ( "G2", 1, Nothing ) ))
        , test "an empty object is no connection" <|
            \_ ->
                Decode.decodeString Multiplayer.decodeConnection "{}"
                    |> Expect.equal (Ok Multiplayer.emptyConnection)
        , test "a mistyped field fails the decode; null takes the default" <|
            \_ ->
                let
                    decode =
                        Decode.decodeString Multiplayer.decodeConnection
                in
                Expect.all
                    [ \_ -> decode """{"hostSlot":"2"}""" |> Result.toMaybe |> Expect.equal Nothing
                    , \_ -> decode """{"seats":[{"slot":1,"connected":"no"}]}""" |> Result.toMaybe |> Expect.equal Nothing
                    , \_ -> decode """{"deadlineMs":"soon"}""" |> Result.toMaybe |> Expect.equal Nothing
                    , \_ -> decode """{"hostSlot":null,"roomId":null,"seats":null}""" |> Expect.equal (Ok Multiplayer.emptyConnection)
                    , \_ -> decode """{"state":"weird","change":"odd"}""" |> Expect.equal (Ok Multiplayer.emptyConnection)
                    , \_ -> decode """{"seats":[{"slot":2,"name":null}]}""" |> Result.map .seats |> Expect.equal (Ok [ { slot = 2, name = "", connected = True } ])
                    ]
                    ()
        , test "the banner and the connection port build" <|
            \_ ->
                let
                    _ =
                        MultiplayerUI.viewConnectionBanner
                            { connection = { emptyConn | state = HostLost, deadlineMs = Just 5000 }
                            , nowMs = 0
                            , labels = MultiplayerUI.finnishConnectionLabels
                            , onContinueSolo = ()
                            , onLeave = ()
                            }

                    _ =
                        Ports.multiplayerConnectionChanged (always ())
                in
                MultiplayerUI.englishConnectionLabels.becameHost "ROOMA"
                    |> Expect.equal "You are now hosting room ROOMA"
        , test "the banner shows controller glyphs beside its buttons only when given" <|
            \_ ->
                let
                    cfg =
                        { connection = { emptyConn | state = HostLost, deadlineMs = Just 15000 }
                        , nowMs = 0
                        , labels = MultiplayerUI.englishConnectionLabels
                        , onContinueSolo = ()
                        , onLeave = ()
                        }

                    hint name =
                        Selector.attribute (Attr.attribute "data-xbox-hint" name)
                in
                Expect.all
                    [ \_ ->
                        MultiplayerUI.viewConnectionBannerWithHints (Just { continueSolo = BtnStart, leave = BtnView }) cfg
                            |> Query.fromHtml
                            |> Query.findAll [ Selector.tag "button" ]
                            |> Expect.all
                                [ Query.index 0 >> Query.has [ Selector.containing [ hint "Start" ], Selector.text "Continue solo" ]
                                , Query.index 1 >> Query.has [ Selector.containing [ hint "View" ], Selector.text "Leave" ]
                                ]
                    , \_ ->
                        MultiplayerUI.viewConnectionBanner cfg
                            |> Query.fromHtml
                            |> Query.findAll [ hint "Start" ]
                            |> Query.count (Expect.equal 0)
                    , \_ ->
                        MultiplayerUI.viewConnectionBanner cfg
                            |> Query.fromHtml
                            |> Query.has [ Selector.text "0:15" ]
                    ]
                    ()
        , test "the banner text and glyphs scale with the game view" <|
            \_ ->
                MultiplayerUI.viewConnectionBannerWithHints (Just { continueSolo = BtnStart, leave = BtnView })
                    { connection = { emptyConn | state = HostLost, deadlineMs = Just 15000 }
                    , nowMs = 0
                    , labels = MultiplayerUI.englishConnectionLabels
                    , onContinueSolo = ()
                    , onLeave = ()
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.class "hud-notice-text" ]
                        , Query.find [ Selector.attribute (Attr.attribute "data-xbox-hint" "Start") ]
                            >> Query.has [ Selector.style "height" "1.5em" ]
                        ]
        , test "a takeover in progress offers Continue solo and Leave" <|
            \_ ->
                MultiplayerUI.viewConnectionBannerWithHints (Just { continueSolo = BtnStart, leave = BtnView })
                    { connection = { emptyConn | state = Migrating }
                    , nowMs = 0
                    , labels = MultiplayerUI.englishConnectionLabels
                    , onContinueSolo = ()
                    , onLeave = ()
                    }
                    |> Query.fromHtml
                    |> Query.findAll [ Selector.tag "button" ]
                    |> Expect.all
                        [ Query.count (Expect.equal 2)
                        , Query.index 0 >> Query.has [ Selector.containing [ Selector.attribute (Attr.attribute "data-xbox-hint" "Start") ], Selector.text "Continue solo" ]
                        , Query.index 1 >> Query.has [ Selector.text "Leave" ]
                        ]
        , test "without Leave the banner offers only Continue solo" <|
            \_ ->
                let
                    banner state =
                        MultiplayerUI.viewConnectionBannerWith { hints = Just { continueSolo = BtnStart, leave = BtnView }, showLeave = False }
                            { connection = { emptyConn | state = state, deadlineMs = Just 15000 }
                            , nowMs = 0
                            , labels = MultiplayerUI.englishConnectionLabels
                            , onContinueSolo = ()
                            , onLeave = ()
                            }
                            |> Query.fromHtml
                in
                Expect.all
                    [ \_ ->
                        banner HostLost
                            |> Query.findAll [ Selector.tag "button" ]
                            |> Expect.all
                                [ Query.count (Expect.equal 1)
                                , Query.first >> Query.has [ Selector.text "Continue solo" ]
                                ]
                    , \_ ->
                        banner Migrating
                            |> Query.findAll [ Selector.tag "button" ]
                            |> Query.count (Expect.equal 1)
                    , \_ ->
                        banner HostLost
                            |> Query.findAll [ Selector.attribute (Attr.attribute "data-xbox-hint" "View") ]
                            |> Query.count (Expect.equal 0)
                    ]
                    ()
        , test "room states with the new fields still decode as before" <|
            \_ ->
                Decode.decodeString Multiplayer.decodeRoomState roomJson
                    |> Result.map (\r -> ( r.mySlot, List.map .name r.players, r.role ))
                    |> Expect.equal (Ok ( 2, [ "G1" ], Multiplayer.HostCommentator ))
        ]
