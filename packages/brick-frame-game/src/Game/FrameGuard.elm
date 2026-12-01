module Game.FrameGuard exposing
    ( FrameGuard
    , fastFrameMs
    , fastSeconds
    , init
    , limit
    , minRenderScale
    , record
    , safeModeScale
    , scaleStep
    , scaled
    , slowFrameMs
    , slowSeconds
    )

{-| Adaptive canvas resolution guard for 3D games.

When frames stay slow for a sustained window, the canvas renders at a lower
scale step-by-step while the HTML HUD stays sharp. When frames stay fast again,
it steps back up to `ceiling` (1 by default, or `safeModeScale` when limited
after a crash).

-}


{-| Average frame time above this (ms, ~26 fps) counts as slow. Stays above 33 ms
so a 30 Hz power-saving cap never counts as slow by itself.
-}
slowFrameMs : Float
slowFrameMs =
    38


{-| Average frame time below this (ms, ~45 fps) counts as fast enough to step
resolution back up.
-}
fastFrameMs : Float
fastFrameMs =
    22


{-| Seconds of slow frames before resolution steps down.
-}
slowSeconds : Float
slowSeconds =
    2


{-| Seconds of fast frames before resolution steps back up.
-}
fastSeconds : Float
fastSeconds =
    10


{-| How much one step changes the canvas scale (per side).
-}
scaleStep : Float
scaleStep =
    0.15


{-| Lowest canvas scale the guard steps down to (per side).
-}
minRenderScale : Float
minRenderScale =
    0.55


{-| Highest canvas scale (per side) in safe mode after a crash.
-}
safeModeScale : Float
safeModeScale =
    0.7


hitchMs : Float
hitchMs =
    250


smoothing : Float
smoothing =
    0.1


{-| Frame-rate guard state: smoothed `averageMs`, sustained `slowFor` and
`fastFor` timers (seconds), current `scale`, and `ceiling`.
-}
type alias FrameGuard =
    { averageMs : Float
    , slowFor : Float
    , fastFor : Float
    , scale : Float
    , ceiling : Float
    }


{-| Full resolution, starting from a 60 Hz average.
-}
init : FrameGuard
init =
    { averageMs = 1000 / 60, slowFor = 0, fastFor = 0, scale = 1, ceiling = 1 }


{-| Never draw above `ceiling` (clamped between `minRenderScale` and 1).
-}
limit : Float -> FrameGuard -> FrameGuard
limit ceiling guard =
    let
        top : Float
        top =
            clamp minRenderScale 1 ceiling
    in
    { guard | ceiling = top, scale = min top guard.scale }


{-| Count one frame of `dtMs` milliseconds.
-}
record : Float -> FrameGuard -> FrameGuard
record dtMs guard =
    if dtMs <= 0 || dtMs > hitchMs then
        guard

    else
        let
            average : Float
            average =
                guard.averageMs + smoothing * (dtMs - guard.averageMs)

            seconds : Float
            seconds =
                dtMs / 1000

            slowFor : Float
            slowFor =
                if average > slowFrameMs then
                    guard.slowFor + seconds

                else
                    0

            fastFor : Float
            fastFor =
                if average < fastFrameMs then
                    guard.fastFor + seconds

                else
                    0
        in
        if slowFor >= slowSeconds && guard.scale > minRenderScale then
            { averageMs = (slowFrameMs + fastFrameMs) / 2
            , slowFor = 0
            , fastFor = 0
            , scale = max minRenderScale (guard.scale - scaleStep)
            , ceiling = guard.ceiling
            }

        else if fastFor >= fastSeconds && guard.scale < guard.ceiling then
            { averageMs = average
            , slowFor = 0
            , fastFor = 0
            , scale = min guard.ceiling (guard.scale + scaleStep)
            , ceiling = guard.ceiling
            }

        else
            { averageMs = average
            , slowFor = slowFor
            , fastFor = fastFor
            , scale = guard.scale
            , ceiling = guard.ceiling
            }


{-| A canvas side (CSS pixels) at the guard's scale, at least 1 pixel.
-}
scaled : FrameGuard -> Int -> Int
scaled guard size =
    if guard.scale >= 1 then
        size

    else
        max 1 (round (toFloat size * guard.scale))
