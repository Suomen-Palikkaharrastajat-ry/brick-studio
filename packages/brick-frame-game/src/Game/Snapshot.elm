module Game.Snapshot exposing (effects, subscriptions)

{-| Shared `Game.Ports`-backed wiring for `Studio.Snapshot` in Brick Frame games.

Games that include `Game.Ports` and initialize `initSnapshots(ports)` in
`main.js` can pass `Game.Snapshot.effects` to `Studio.Snapshot.update` /
`close` / `handleEscape` and `Game.Snapshot.subscriptions` to their top-level
`subscriptions`.

@docs effects, subscriptions

-}

import Game.Ports as GamePorts
import Studio.Snapshot as Snapshot


{-| Outgoing snapshot port commands backed by `Game.Ports`.
-}
effects : Snapshot.Effects msg
effects =
    { captureRender = GamePorts.captureRender
    , cancelSnapshot = GamePorts.cancelSnapshot
    , saveSnapshot = GamePorts.saveSnapshot
    }


{-| Path-tracer progress, completion, and error subscriptions backed by
`Game.Ports`, active while `model` is open.
-}
subscriptions : (Snapshot.Msg -> msg) -> Snapshot.Model -> Sub msg
subscriptions toMsg model =
    Snapshot.subscriptions
        { snapshotReady = GamePorts.snapshotReady
        , snapshotProgress = GamePorts.snapshotProgress
        , snapshotFailed = GamePorts.snapshotFailed
        }
        model
        |> Sub.map toMsg
