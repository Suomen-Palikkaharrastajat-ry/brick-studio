module Game.MultiplayerUI exposing
    ( CommentatorHeaderConfig
    , ConnectionBannerConfig
    , ConnectionHints
    , ConnectionLabels
    , CountdownConfig
    , SlotBadgeConfig
    , englishConnectionLabels
    , finnishConnectionLabels
    , viewCommentatorHeader
    , viewConnectionBanner
    , viewConnectionBannerWith
    , viewConnectionBannerWithHints
    , viewCountdownOverlay
    , viewPlayerBadge
    , viewRoster
    , viewRosterWithConnection
    , viewWaitingSlotCard
    )

{-| Universal UI components for 2-4 player WebRTC multiplayer sessions:
Host Commentator top bar, player status badges, waiting slot frames, countdown
overlays, and the connection banner of resilient rooms.
-}

import Game.HudScale as HudScale
import Game.Multiplayer as Multiplayer exposing (Connection, ConnectionState(..), RemotePlayer, RoleChange(..), RoomState, RoomStatus(..))
import Game.XboxHints as XboxHints
import Html exposing (Html, button, div, span, text)
import Html.Attributes as Attr
import Html.Events exposing (onClick)


type alias CommentatorHeaderConfig msg =
    { room : RoomState
    , startLabel : String
    , onCopyShareLink : msg
    , onStartCountdown : msg
    }


{-| Floating commentator control bar positioned at top center of host screen.
-}
viewCommentatorHeader : CommentatorHeaderConfig msg -> Html msg
viewCommentatorHeader cfg =
    div
        [ Attr.class "absolute top-3 inset-x-0 mx-auto w-fit z-30 flex items-center gap-3 px-4 py-2 rounded-2xl bg-slate-950/90 backdrop-blur-md border border-white/10 shadow-2xl pointer-events-auto"
        ]
        [ span
            [ Attr.class "font-mono font-extrabold text-sky-400 text-xs px-2.5 py-1 rounded-lg bg-sky-500/10 border border-sky-500/30" ]
            [ text ("ROOM: " ++ cfg.room.roomId) ]
        , span
            [ Attr.class "text-xs font-bold text-slate-300 tabular-nums" ]
            [ text (playerCount cfg.room ++ " players") ]
        , button
            [ Attr.type_ "button"
            , onClick cfg.onCopyShareLink
            , Attr.class "text-xs font-bold px-2.5 py-1 rounded-xl bg-slate-800 hover:bg-slate-700 active:scale-95 text-slate-200 transition-all flex items-center gap-1.5 cursor-pointer border border-white/10"
            ]
            [ text "Copy Link" ]
        , case cfg.room.status of
            Lobby ->
                button
                    [ Attr.type_ "button"
                    , onClick cfg.onStartCountdown
                    , Attr.class "text-xs font-black px-3.5 py-1 rounded-xl bg-gradient-to-r from-emerald-500 to-teal-500 hover:brightness-110 active:scale-95 text-slate-950 shadow-lg shadow-emerald-500/25 transition-all flex items-center gap-1.5 cursor-pointer"
                    ]
                    [ text cfg.startLabel ]

            Countdown n ->
                span
                    [ Attr.class "text-xs font-extrabold text-amber-400 uppercase tracking-wider px-2.5 py-1 rounded-lg bg-amber-500/10 border border-amber-500/20" ]
                    [ text ("STARTING IN " ++ String.fromInt n ++ "...") ]

            InRace ->
                span
                    [ Attr.class "text-xs font-extrabold text-emerald-400 uppercase tracking-wider px-2.5 py-1 rounded-lg bg-emerald-500/10 border border-emerald-500/20" ]
                    [ text "RACE IN PROGRESS" ]

            Finished ->
                span
                    [ Attr.class "text-xs font-extrabold text-purple-400 uppercase tracking-wider px-2.5 py-1 rounded-lg bg-purple-500/10 border border-purple-500/20" ]
                    [ text "RACE FINISHED" ]
        ]


{-| "2/8" style count of the players in a room against its capacity.
-}
playerCount : RoomState -> String
playerCount room =
    String.fromInt (List.length room.players) ++ "/" ++ String.fromInt room.maxPlayers


{-| Roster strip for the lobby: every slot of the room, with the name of the
player in it or an open seat.
-}
viewRoster : RoomState -> Html msg
viewRoster room =
    div
        [ Attr.class "flex flex-wrap items-center justify-center gap-1.5" ]
        (List.map (viewRosterSeat room) (List.range 1 room.maxPlayers))


{-| `viewRoster` with the seats of players who dropped out greyed and marked
with `reconnectingLabel` (e.g. "reconnecting…") while the room keeps them.
-}
viewRosterWithConnection : { connection : Connection, reconnectingLabel : String } -> RoomState -> Html msg
viewRosterWithConnection cfg room =
    div
        [ Attr.class "flex flex-wrap items-center justify-center gap-1.5" ]
        (List.map
            (\slot ->
                if Multiplayer.seatConnected cfg.connection slot then
                    viewRosterSeat room slot

                else
                    viewDroppedSeat cfg.reconnectingLabel room slot
            )
            (List.range 1 room.maxPlayers)
        )


viewDroppedSeat : String -> RoomState -> Int -> Html msg
viewDroppedSeat label room slot =
    case List.filter (\p -> p.slot == slot) room.players |> List.head of
        Just p ->
            span
                [ Attr.class "px-2 py-0.5 rounded-lg text-xs font-semibold border border-dashed border-slate-600 text-slate-400 opacity-60 truncate max-w-[12rem]"
                , Attr.title ("Slot " ++ String.fromInt slot)
                ]
                [ text (p.name ++ " · " ++ label) ]

        Nothing ->
            viewRosterSeat room slot


viewRosterSeat : RoomState -> Int -> Html msg
viewRosterSeat room slot =
    case List.filter (\p -> p.slot == slot) room.players |> List.head of
        Just p ->
            span
                [ Attr.class ("px-2 py-0.5 rounded-lg text-xs font-bold border truncate max-w-[9rem] " ++ Multiplayer.slotBadgeClass slot)
                , Attr.title ("Slot " ++ String.fromInt slot)
                ]
                [ text
                    (p.name
                        ++ (if slot == room.mySlot then
                                " (you)"

                            else
                                ""
                           )
                    )
                ]

        Nothing ->
            span
                [ Attr.class "px-2 py-0.5 rounded-lg text-xs font-semibold border border-dashed border-slate-700 text-slate-500"
                , Attr.title ("Slot " ++ String.fromInt slot)
                ]
                [ text ("Slot " ++ String.fromInt slot ++ " open") ]


type alias SlotBadgeConfig =
    { slot : Int
    , name : String
    , speedLabel : String
    , finished : Bool
    }


{-| Player info pill positioned over a viewport quadrant.
-}
viewPlayerBadge : SlotBadgeConfig -> Html msg
viewPlayerBadge cfg =
    div
        [ Attr.class "absolute top-2 left-2 z-10 flex items-center gap-2 px-2.5 py-1 rounded-xl bg-slate-900/80 backdrop-blur-md border border-white/10 shadow-lg" ]
        [ span
            [ Attr.class ("px-1.5 py-0.5 rounded text-[10px] font-black uppercase " ++ Multiplayer.slotBadgeClass cfg.slot) ]
            [ text ("P" ++ String.fromInt cfg.slot) ]
        , span [ Attr.class "text-xs font-bold text-white truncate max-w-[110px]" ] [ text cfg.name ]
        , span [ Attr.class "text-xs font-mono font-bold text-sky-400" ] [ text cfg.speedLabel ]
        , if cfg.finished then
            span [ Attr.class "text-xs font-black text-emerald-400" ] [ text "FINISHED" ]

          else
            text ""
        ]


{-| Empty slot card when waiting for a remote player to join.
-}
viewWaitingSlotCard : Int -> String -> String -> Html msg
viewWaitingSlotCard slot roomId roleLabel =
    div
        [ Attr.class "relative w-full h-full flex flex-col items-center justify-center border border-dashed border-slate-800 bg-slate-950/60 p-4 text-center select-none" ]
        [ span
            [ Attr.class ("px-2.5 py-0.5 rounded-full text-xs font-black uppercase tracking-wider mb-2 " ++ Multiplayer.slotBadgeClass slot) ]
            [ text ("Slot " ++ String.fromInt slot) ]
        , span [ Attr.class "text-xs font-semibold text-slate-400" ]
            [ text ("Waiting for " ++ roleLabel ++ " to join...") ]
        , span [ Attr.class "text-[11px] font-mono text-slate-500 mt-1" ]
            [ text ("Invite: #room=" ++ roomId) ]
        ]


type alias CountdownConfig =
    { secondsRemaining : Int
    }


{-| Large center-screen countdown display.
-}
viewCountdownOverlay : CountdownConfig -> Html msg
viewCountdownOverlay cfg =
    div
        [ Attr.class "absolute inset-0 z-50 flex flex-col items-center justify-center pointer-events-none bg-black/60" ]
        [ div
            [ Attr.class "text-9xl font-black font-mono tracking-tight select-none"
            , Attr.style "color" "#fbbf24"
            , Attr.style "text-shadow" "0 0 40px rgba(245, 158, 11, 0.7)"
            ]
            [ text
                (if cfg.secondsRemaining > 0 then
                    String.fromInt cfg.secondsRemaining

                 else
                    "GO!"
                )
            ]
        ]


{-| The words of `viewConnectionBanner`. `becameHost` gets the room code,
`hostChanged` and `rejoinedAsPlayer` the new host's name.
-}
type alias ConnectionLabels =
    { hostLost : String
    , reconnecting : String
    , migrating : String
    , becameHost : String -> String
    , hostChanged : String -> String
    , rejoinedAsPlayer : String -> String
    , continueSolo : String
    , leave : String
    }


{-| English `ConnectionLabels`.
-}
englishConnectionLabels : ConnectionLabels
englishConnectionLabels =
    { hostLost = "Host disconnected — waiting for them to return…"
    , reconnecting = "Reconnecting to the room…"
    , migrating = "Taking over the room…"
    , becameHost = \roomId -> "You are now hosting room " ++ roomId
    , hostChanged = \name -> name ++ " is now hosting"
    , rejoinedAsPlayer = \name -> name ++ " is hosting now — you rejoined as a player."
    , continueSolo = "Continue solo"
    , leave = "Leave"
    }


{-| Finnish `ConnectionLabels`.
-}
finnishConnectionLabels : ConnectionLabels
finnishConnectionLabels =
    { hostLost = "Isännän yhteys katkesi — odotetaan sen paluuta…"
    , reconnecting = "Yhdistetään huoneeseen uudelleen…"
    , migrating = "Otetaan huone hoitoon…"
    , becameHost = \roomId -> "Olet nyt huoneen " ++ roomId ++ " isäntä"
    , hostChanged = \name -> name ++ " on nyt isäntä"
    , rejoinedAsPlayer = \name -> name ++ " on nyt isäntä — palasit pelaajaksi."
    , continueSolo = "Jatka yksin"
    , leave = "Poistu"
    }


{-| What `viewConnectionBanner` shows: the room's `connection`, the time now
(`Time.posixToMillis`, for the countdown to `deadlineMs`), its words, and the
messages of its two buttons while the host is lost. `onContinueSolo` should
send `Game.Ports.leaveMultiplayerRoom ()` and stay on the race/sail page;
`onLeave` is the game's usual Leave.
-}
type alias ConnectionBannerConfig msg =
    { connection : Connection
    , nowMs : Float
    , labels : ConnectionLabels
    , onContinueSolo : msg
    , onLeave : msg
    }


{-| A banner across the top of the game for a resilient room's connection:
the host lost (with a countdown, Continue solo and Leave), the room being
taken over by this page (Continue solo and Leave: the takeover may hang on
a slow network), the room reconnecting, or a change of host for a few
seconds. Nothing while all is well. Its text is `hud-notice-text` and the
rest is sized in `em`, so it follows the game view inside a `hud-scope`
(see `Game.HudScale`).
-}
viewConnectionBanner : ConnectionBannerConfig msg -> Html msg
viewConnectionBanner =
    viewConnectionBannerWithHints Nothing


{-| The controller buttons that press the banner's Continue solo and Leave
(e.g. `{ continueSolo = BtnStart, leave = BtnView }`). The game maps those
buttons itself; the banner only shows their glyphs.
-}
type alias ConnectionHints =
    { continueSolo : XboxHints.Button
    , leave : XboxHints.Button
    }


{-| `viewConnectionBanner` with controller glyphs beside its buttons while a
gamepad is connected (`Just hints`), so a player on a controller can see
which buttons answer it. `Nothing` is `viewConnectionBanner`.
-}
viewConnectionBannerWithHints : Maybe ConnectionHints -> ConnectionBannerConfig msg -> Html msg
viewConnectionBannerWithHints hints =
    viewConnectionBannerWith { hints = hints, showLeave = True }


{-| The banner with all its options: controller `hints` (as
`viewConnectionBannerWithHints`) and `showLeave`. With `showLeave = False`
the banner offers only Continue solo while the host is lost or the room is
being taken over, for a page where leaving the room and continuing solo
are the same thing (e.g. a vehicle editor); `onLeave` is then never sent.
-}
viewConnectionBannerWith : { hints : Maybe ConnectionHints, showLeave : Bool } -> ConnectionBannerConfig msg -> Html msg
viewConnectionBannerWith { hints, showLeave } cfg =
    let
        c =
            cfg.connection

        countdown =
            case Multiplayer.connectionSecondsLeft cfg.nowMs c of
                Just secs ->
                    " " ++ String.fromInt (secs // 60) ++ ":" ++ String.padLeft 2 '0' (String.fromInt (modBy 60 secs))

                Nothing ->
                    ""

        bar tone content =
            div
                [ Attr.class ("absolute top-14 inset-x-0 mx-auto w-fit max-w-[92vw] z-40 flex flex-wrap items-center justify-center gap-[0.67em] px-[1.33em] py-[0.67em] rounded-[1.33em] backdrop-blur-md border shadow-2xl pointer-events-auto font-bold " ++ HudScale.noticeTextClass ++ " " ++ tone)
                , Attr.attribute "role" "status"
                , Attr.attribute "aria-live" "polite"
                ]
                content

        warning =
            "bg-amber-950/90 border-amber-500/40 text-amber-100"

        info =
            "bg-slate-950/90 border-sky-500/40 text-sky-100"

        glyph pick =
            case hints of
                Just h ->
                    [ XboxHints.badgeScaled (pick h) ]

                Nothing ->
                    []

        button_ label msg primary pick =
            button
                [ Attr.type_ "button"
                , onClick msg
                , Attr.class
                    (if primary then
                        "inline-flex items-center gap-[0.5em] px-[0.75em] py-[0.33em] rounded-[1em] bg-amber-400 hover:brightness-110 active:scale-95 text-slate-950 font-black cursor-pointer transition-all"

                     else
                        "inline-flex items-center gap-[0.5em] px-[0.75em] py-[0.33em] rounded-[1em] bg-slate-800 hover:bg-slate-700 active:scale-95 text-slate-200 border border-white/10 cursor-pointer transition-all"
                    )
                ]
                (glyph pick ++ [ text label ])

        lostButtons =
            button_ cfg.labels.continueSolo cfg.onContinueSolo True .continueSolo
                :: (if showLeave then
                        [ button_ cfg.labels.leave cfg.onLeave False .leave ]

                    else
                        []
                   )
    in
    case c.state of
        HostLost ->
            bar warning (span [] [ text (cfg.labels.hostLost ++ countdown) ] :: lostButtons)

        Migrating ->
            bar warning (span [] [ text cfg.labels.migrating ] :: lostButtons)

        Reconnecting ->
            bar warning [ span [] [ text cfg.labels.reconnecting ] ]

        _ ->
            case c.change of
                BecameHost ->
                    bar info [ span [] [ text (cfg.labels.becameHost c.roomId) ] ]

                HostChanged ->
                    bar info [ span [] [ text (cfg.labels.hostChanged c.changeName) ] ]

                RejoinedAsPlayer ->
                    bar info [ span [] [ text (cfg.labels.rejoinedAsPlayer c.changeName) ] ]

                NoChange ->
                    text ""
