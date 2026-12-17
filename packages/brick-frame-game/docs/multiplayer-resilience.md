# Resilient multiplayer rooms: how a game wires them

`runtime/multiplayer.js` can keep a room going when its host reloads, drops
off the network or leaves, and lets a dropped player back into its seat. It is
**off by default**; a game turns it on and adds a banner. Nothing else about
the room ports changes.

## 1. Turn it on (`main.js`)

```js
const { ports } = bootGame({
  // ...the game's own options...
  multiplayer: { resilient: true },
})
```

`bootGame` passes `multiplayer` to `createMultiplayerManager(ports, url, options)`.
Other options (tests only): `storage` (default `sessionStorage`),
`BroadcastChannel`, `window`, `now`, `setTimeout`/`clearTimeout`/`setInterval`/`clearInterval`.

With `resilient: true`:

- each tab has a stable player id (`sessionStorage['brick-mp.playerId']`),
  so a player who drops (or reloads) gets its seat, progress and finish back
  within `MP_TIMING.RECONNECT_GRACE_MS` (60 s);
- the room is saved in `sessionStorage` (`brick-mp.session.<ROOM>`), so a
  reloaded page (and the `#room=` auto-join, which now calls
  `resumeOrJoin`) re-opens the room as its host, or rejoins as the player in
  the same seat;
- `joinMultiplayerRoom` for the room the page is already in (as host or
  player) only changes the vehicle;
- the host pings its guests every 2 s; a guest that hears nothing for 6 s,
  sees its channel or the room close, or is told the host is leaving, shows
  "host lost" with a deadline;
- the host's own signalling reconnects on its own ("Reconnecting…");
- **host migration**: when the host does not come back within the grace,
  the first connected player (by seat) takes the room over, keeping its own
  seat (sails factions stay put), the course, capacity, status and the other
  seats; the others follow it. Leave on the host hands the room to the first
  connected player at once instead of closing it (the room is closed only
  when the host is alone). A host whose signalling failed for 10 s while
  another took over rejoins as a player in its old seat.

The share.js options it uses (`Broadcaster` `reconnect`, `closeOnUnload:
false`, `takeover`, `stop({ notifyRoom: false })`; `Viewer`
`reconnectOnClosed`, `onChannelClose`) are all off by default for other users
of share.js (brick-city).

## 2. Subscribe to the connection (`Main.elm`)

```elm
import Game.Multiplayer as Multiplayer
import Game.MultiplayerUI as MultiplayerUI
import Game.Ports as GamePorts
import Task
import Time

type Msg
    = ...
    | MultiplayerConnectionChanged Decode.Value
    | ContinueSolo
    | GotNow Time.Posix

-- model: connection : Multiplayer.Connection   (init: Multiplayer.emptyConnection)
--        nowMs : Float                         (the banner counts down to deadlineMs)

subscriptions model =
    Sub.batch
        [ ...
        , GamePorts.multiplayerConnectionChanged MultiplayerConnectionChanged
          -- keep the countdown ticking while there is one
        , if model.connection.deadlineMs /= Nothing then
            Time.every 1000 GotNow

          else
            Sub.none
        ]

update msg model =
    case msg of
        MultiplayerConnectionChanged value ->
            case Decode.decodeValue Multiplayer.decodeConnection value of
                Ok connection ->
                    ( { model | connection = connection }
                      -- a deadline appeared: read the clock now, not at the next tick,
                      -- or the banner shows a wrong countdown for up to a second
                    , if connection.deadlineMs /= Nothing && model.connection.deadlineMs == Nothing then
                        Task.perform GotNow Time.now

                      else
                        Cmd.none
                    )

                Err _ ->
                    ( model, Cmd.none )

        GotNow t ->
            ( { model | nowMs = toFloat (Time.posixToMillis t) }, Cmd.none )

        ContinueSolo ->
            -- Leave the room but stay on the race/sail page, playing alone:
            --  * clear `#room=CODE` from the URL (a reload would rejoin it),
            --  * set the game's play mode back to solo,
            --  * the room-state handler (`decodeRoomUpdate` -> Nothing) then
            --    clears the room; reset `connection` there too.
            ( { model | playMode = Solo, connection = Multiplayer.emptyConnection }
            , Cmd.batch
                [ GamePorts.leaveMultiplayerRoom ()
                , GamePorts.setUrlHash "" -- or the game's own solo hash (e.g. its build link)
                ]
            )

        RoomUpdate Nothing ->
            -- however the room ended (Leave, Continue solo, an error)
            ( { model | room = Nothing, connection = Multiplayer.emptyConnection }, Cmd.none )
```

`Connection` is separate from `RoomState`, which keeps its fields, so a
game on an older brick-studio pin and one on a newer pin both compile.

## 3. Show the banner (race / sail / garage views)

```elm
MultiplayerUI.viewConnectionBanner
    { connection = model.connection
    , nowMs = model.nowMs
    , labels = MultiplayerUI.finnishConnectionLabels -- or englishConnectionLabels, or the game's I18n
    , onContinueSolo = ContinueSolo
    , onLeave = LeaveRoom -- the game's existing Leave message
    }
```

```elm
viewConnectionBanner : ConnectionBannerConfig msg -> Html msg
viewConnectionBannerWithHints : Maybe ConnectionHints -> ConnectionBannerConfig msg -> Html msg
viewConnectionBannerWith :
    { hints : Maybe ConnectionHints, showLeave : Bool }
    -> ConnectionBannerConfig msg -> Html msg

type alias ConnectionHints =
    { continueSolo : XboxHints.Button, leave : XboxHints.Button }

type alias ConnectionBannerConfig msg =
    { connection : Connection, nowMs : Float, labels : ConnectionLabels
    , onContinueSolo : msg, onLeave : msg }

type alias ConnectionLabels =
    { hostLost : String, reconnecting : String, migrating : String
    , becameHost : String -> String        -- room code
    , hostChanged : String -> String       -- new host's name
    , rejoinedAsPlayer : String -> String  -- new host's name
    , continueSolo : String, leave : String }
```

On a gamepad, use `viewConnectionBannerWithHints (Just { continueSolo =
XboxHints.BtnStart, leave = XboxHints.BtnView }) config` while a controller
is connected (`Nothing` is the plain banner); it shows the glyphs beside the
buttons. The game maps the buttons itself: while `connection.state` is
`HostLost` or `Migrating`, check them **before** the gameplay/menu mappings
(Start would otherwise pause, View open a menu):

```elm
case ( model.connection.state, pressed ) of
    ( Multiplayer.HostLost, Start ) -> update ContinueSolo model
    ( Multiplayer.HostLost, View ) -> update LeaveRoom model
    ( Multiplayer.Migrating, Start ) -> update ContinueSolo model
    ( Multiplayer.Migrating, View ) -> update LeaveRoom model
    _ -> gameplayGamepad pressed model
```

While this page is taking the room over (`Migrating`) the banner offers
Continue solo as well as Leave: a takeover can hang on a slow network, and
leaving mid-takeover is safe (the runtime stops the new broadcaster and its
retries, reports no room, and the next in line takes the room).

On a page where leaving the room and continuing solo are the same thing
(e.g. a vehicle editor reached from a race), use
`viewConnectionBannerWith { hints = hints, showLeave = False } config`: the
banner then shows only Continue solo while the host is lost or the room is
being taken over, and `onLeave` is never sent (`viewConnectionBanner` and
`viewConnectionBannerWithHints` are `showLeave = True`).

The banner's text is `hud-notice-text` and the rest is sized in `em`
(controller glyphs are `XboxHints.badgeScaled`), so it follows the game
view: put it inside the view's HUD root marked `hud-scope`
(`Game.HudScale.scopeClass`, an `absolute inset-0` box) and each half of a
split screen sizes its own banner; outside a scope it follows the small
viewport. The utilities live in `brick-frame-ui/game.css`; check that the
game's built CSS has `.hud-notice-text` (Tailwind must scan
`brick-frame-game/src`).

It renders nothing while all is well. In the lobby,
`MultiplayerUI.viewRosterWithConnection { connection, reconnectingLabel }
room` greys the seats of players who dropped out (`viewRoster` still works).

## 4. Handle a change of role mid-session

`multiplayerRoomStateChanged` may now change `role` (and `mySlot` stays) in
the middle of a session:

- **JoinedPlayer → HostCommentator**: this page took the room over
  (`connection.change == BecameHost`). The game must treat itself as host
  from that room state on: show the host controls (e.g. the lobby's start
  button / `viewCommentatorHeader`), and send `startMultiplayerCountdown`
  when the host would. A race in progress (`InRace`) goes on; a countdown
  restarts from 3.
- **HostCommentator → JoinedPlayer**: a reloaded host found its room taken
  over (`connection.change == RejoinedAsPlayer`) and is now a player in the
  room. Hide the host controls.

Read the role from every room state; do not keep it from the room's start.
`hostSlot` in `Connection` says who hosts (1 unless the room was taken over).

## 5. Timings (`MP_TIMING` in `runtime/multiplayer.js`)

| Constant | ms | Meaning |
|---|---|---|
| `HOST_PING_MS` | 2000 | host pings its guests |
| `HOST_SILENCE_MS` | 6000 | guest reports the host lost |
| `RECONNECT_GRACE_MS` | 60000 | a dropped player's seat is kept |
| `HOST_RESUME_WINDOW_MS` | 10000 | a reloaded host tries to re-open its room |
| `GRACE_LEAVE_MS` / `GRACE_UNEXPLAINED_MS` / `GRACE_RELOAD_MS` | 3000 / 15000 / 20000 | guests wait for the host |
| `CANDIDATE_STAGGER_MS` | 3000 | gap between takeover candidates |
| `SUCCESSOR_RETRY_MS` / `SUCCESSOR_WINDOW_MS` | 500 / 5000 | a named successor retries a refused takeover |
| `DEMOTE_AFTER_MS` | 10000 | a host with failed signalling and no guests becomes a guest |
| `SESSION_MAX_AGE_MS` | 120000 | a saved room is resumed |

## 6. Signalling worker

The client works with the current `broadcast-signaling` worker. A newer one
(notes/signaling, `takeover=1` + WebSocket auto-response `ping`/`pong`) also
lets a takeover replace a host socket that stopped answering for 25 s
(half-open), which the old worker keeps refusing with 409 until it times out.

## 7. Caveats

- **`pagehide` always says `reload`.** A page cannot tell a reload from a
  closed tab, so a host closing its tab makes its guests wait the reload
  grace (20 s) before one takes over. Leave (in the game) hands over at once.
- **Leaving on purpose frees the seat at once.** A player's Leave sends
  `leaving`, a host's Leave names a successor, and the new host keeps no
  seat for a host that left on purpose; only drops keep a seat for 60 s.
- **Duplicated tabs** are told apart by the BroadcastChannel check (a new
  player id and tab id). Without BroadcastChannel, a duplicated tab looks
  like a reload of the same tab and takes over its seat.
- **Mixed versions during a rollout.** Pages on the old runtime (or a game
  without `resilient: true`) send joins without a player id: a resilient host
  seats them as before (no seat grace for them), and they never take a room
  over. An old host does not ping, so its resilient guests skip the silence
  check for it (they still notice its channel or room closing); an old
  host's Leave still closes the room. Roll out to both games at once,
  and deploy the signalling worker (stale-socket takeover) independently: the
  client works with the old worker too.
