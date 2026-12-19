module Game.Quality exposing
    ( FrameMonitor
    , QualityMode(..)
    , QualityTier(..)
    , antialiasEnabled
    , edgeShaderEnabled
    , fromString
    , initMonitor
    , initialTier
    , isAdaptive
    , modeFromString
    , modeToString
    , nextMode
    , recordFrame
    , renderScaleCeiling
    , resolveTier
    , stepDown
    , toString
    )

{-| Three-tier adaptive graphics quality (`High`, `Balanced`, `Low`) and user
preference mode (`Auto` or `Fixed QualityTier`) shared by Brick Frame games.

In `Auto` mode, high-end desktops run at full detail (`High`), mobile devices
and mid-range hardware start at `Balanced`, and low-memory devices start at
`Low`. During gameplay, `FrameMonitor` watches for sustained slow canvas
scaling or repeated frame hitches (`dtMs > 80 ms`, decaying over clean frames)
and proactively steps quality down one tier at a time for the current session.

Players can also pick a deterministic `Fixed` tier from the settings menu,
which bypasses mobile clamping and disables automatic step-downs. Post-crash
`safeMode` still forces `Low` for that single recovery load.

-}


{-| Rendering and resource quality tier.
-}
type QualityTier
    = High
    | Balanced
    | Low


{-| Player-selectable graphics quality preference: adaptive (`Auto`) or locked
to an explicit `QualityTier`.
-}
type QualityMode
    = Auto
    | Fixed QualityTier


{-| Serialise a quality tier for ports and session hooks.
-}
toString : QualityTier -> String
toString tier =
    case tier of
        High ->
            "high"

        Balanced ->
            "balanced"

        Low ->
            "low"


{-| Parse a quality tier from JS boot flags.
-}
fromString : String -> Maybe QualityTier
fromString raw =
    case String.toLower (String.trim raw) of
        "high" ->
            Just High

        "balanced" ->
            Just Balanced

        "low" ->
            Just Low

        _ ->
            Nothing


{-| Serialise a user quality mode for ports and `localStorage`.
-}
modeToString : QualityMode -> String
modeToString mode =
    case mode of
        Auto ->
            "auto"

        Fixed tier ->
            toString tier


{-| Parse a user quality mode from JS boot flags or `localStorage`.
-}
modeFromString : String -> Maybe QualityMode
modeFromString raw =
    case String.toLower (String.trim raw) of
        "auto" ->
            Just Auto

        "high" ->
            Just (Fixed High)

        "balanced" ->
            Just (Fixed Balanced)

        "low" ->
            Just (Fixed Low)

        _ ->
            Nothing


{-| Cycle through quality modes in settings: `Auto -> High -> Balanced -> Low -> Auto`.
-}
nextMode : QualityMode -> QualityMode
nextMode mode =
    case mode of
        Auto ->
            Fixed High

        Fixed High ->
            Fixed Balanced

        Fixed Balanced ->
            Fixed Low

        Fixed Low ->
            Auto


{-| True when adaptive scaling and proactive tier step-downs are active.
-}
isAdaptive : QualityMode -> Bool
isAdaptive mode =
    case mode of
        Auto ->
            True

        Fixed _ ->
            False


{-| Step down one tier when the device is under frame-time or memory pressure.
-}
stepDown : QualityTier -> QualityTier
stepDown tier =
    case tier of
        High ->
            Balanced

        Balanced ->
            Low

        Low ->
            Low


{-| Choose the starting quality tier from crash safe-mode, mobile viewport,
and any detected tier from JS.
-}
initialTier : { safeMode : Bool, isMobile : Bool, detected : Maybe QualityTier } -> QualityTier
initialTier opts =
    if opts.safeMode then
        Low

    else
        case opts.detected of
            Just tier ->
                if opts.isMobile && tier == High then
                    Balanced

                else
                    tier

            Nothing ->
                if opts.isMobile then
                    Balanced

                else
                    High


{-| Resolve the active rendering tier from crash safe-mode, the player's
selected `QualityMode`, mobile viewport, and any auto-detected/stepped tier.
An explicit `Fixed` tier bypasses the mobile `High` clamp; `safeMode` still
forces `Low` for the single recovery load.
-}
resolveTier :
    { safeMode : Bool
    , isMobile : Bool
    , mode : QualityMode
    , autoTier : Maybe QualityTier
    }
    -> QualityTier
resolveTier opts =
    if opts.safeMode then
        Low

    else
        case opts.mode of
            Fixed tier ->
                tier

            Auto ->
                initialTier
                    { safeMode = False
                    , isMobile = opts.isMobile
                    , detected = opts.autoTier
                    }


{-| Maximum canvas render scale (per side) for a quality tier.
-}
renderScaleCeiling : QualityTier -> Float
renderScaleCeiling tier =
    case tier of
        High ->
            1.0

        Balanced ->
            1.0

        Low ->
            0.75


{-| Whether expensive edge-line shaders should be enabled for the current
quality tier and dynamic `renderScale`.
-}
edgeShaderEnabled : QualityTier -> Float -> Bool
edgeShaderEnabled tier renderScale =
    tier == High && renderScale >= 1.0


{-| Whether WebGL antialiasing (MSAA) should be requested for the current
quality tier and dynamic `renderScale`. Enabled on `High` and `Balanced` so
mobile Retina screens stay crisp without forcing full edge shaders.
-}
antialiasEnabled : QualityTier -> Float -> Bool
antialiasEnabled tier renderScale =
    tier /= Low && renderScale >= 0.85


{-| Runtime frame-pressure monitor that counts frame hitches (`dtMs > 80`,
decaying after sustained clean frames) and sustained low render scale
(`scale <= 0.65` for longer than `FrameGuard` recovery) to trigger a proactive
tier step-down.
-}
type alias FrameMonitor =
    { hitches : Int
    , cleanSeconds : Float
    , lowScaleSeconds : Float
    , cooldownSeconds : Float
    }


{-| Fresh frame monitor state.
-}
initMonitor : FrameMonitor
initMonitor =
    { hitches = 0
    , cleanSeconds = 0
    , lowScaleSeconds = 0
    , cooldownSeconds = 0
    }


hitchThresholdMs : Float
hitchThresholdMs =
    80


maxTrackedFrameMs : Float
maxTrackedFrameMs =
    250


hitchCountLimit : Int
hitchCountLimit =
    5


hitchDecaySeconds : Float
hitchDecaySeconds =
    6.0


lowScaleThreshold : Float
lowScaleThreshold =
    0.65


lowScaleWindowSeconds : Float
lowScaleWindowSeconds =
    12.0


stepDownCooldownSeconds : Float
stepDownCooldownSeconds =
    8.0


{-| Record one animation frame (`dtMs`, current `renderScale`) and report
whether quality should proactively step down one tier.
-}
recordFrame : Float -> Float -> FrameMonitor -> ( FrameMonitor, Bool )
recordFrame dtMs renderScale monitor =
    if dtMs <= 0 || dtMs > maxTrackedFrameMs then
        ( monitor, False )

    else
        let
            dtSec : Float
            dtSec =
                dtMs / 1000
        in
        if monitor.cooldownSeconds > 0 then
            ( { monitor | cooldownSeconds = max 0 (monitor.cooldownSeconds - dtSec) }, False )

        else
            let
                ( nextHitches, nextCleanSeconds ) =
                    if dtMs > hitchThresholdMs then
                        ( monitor.hitches + 1, 0 )

                    else if monitor.hitches > 0 then
                        let
                            accumulated : Float
                            accumulated =
                                monitor.cleanSeconds + dtSec
                        in
                        if accumulated >= hitchDecaySeconds then
                            ( monitor.hitches - 1, accumulated - hitchDecaySeconds )

                        else
                            ( monitor.hitches, accumulated )

                    else
                        ( 0, 0 )

                nextLowScale : Float
                nextLowScale =
                    if renderScale <= lowScaleThreshold then
                        monitor.lowScaleSeconds + dtSec

                    else
                        max 0 (monitor.lowScaleSeconds - dtSec * 0.5)
            in
            if nextHitches >= hitchCountLimit || nextLowScale >= lowScaleWindowSeconds then
                ( { hitches = 0
                  , cleanSeconds = 0
                  , lowScaleSeconds = 0
                  , cooldownSeconds = stepDownCooldownSeconds
                  }
                , True
                )

            else
                ( { monitor
                    | hitches = nextHitches
                    , cleanSeconds = nextCleanSeconds
                    , lowScaleSeconds = nextLowScale
                  }
                , False
                )
