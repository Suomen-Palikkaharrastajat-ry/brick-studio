module Game.Quality exposing
    ( FrameMonitor
    , QualityTier(..)
    , edgeShaderEnabled
    , fromString
    , initMonitor
    , initialTier
    , recordFrame
    , renderScaleCeiling
    , stepDown
    , toString
    )

{-| Three-tier adaptive graphics quality (`High`, `Balanced`, `Low`) shared by
Brick Frame games.

High-end desktops run at full detail (`High`). Mobile devices and mid-range
hardware start at `Balanced`, while low-memory devices or post-crash restarts
start at `Low`. During gameplay, `FrameMonitor` watches for sustained slow
canvas scaling or repeated frame hitches (`dtMs > 80 ms`) and proactively steps
quality down one tier at a time.

-}


{-| Rendering and resource quality tier.
-}
type QualityTier
    = High
    | Balanced
    | Low


{-| Serialise a quality tier for ports and `localStorage`.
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


{-| Parse a quality tier from JS boot flags or `localStorage`.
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
and any saved/detected tier from JS.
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


{-| Maximum canvas render scale (per side) for a quality tier.
-}
renderScaleCeiling : QualityTier -> Float
renderScaleCeiling tier =
    case tier of
        High ->
            1.0

        Balanced ->
            0.75

        Low ->
            0.7


{-| Whether expensive edge-line shaders and WebGL antialiasing should be
enabled for the current quality tier and dynamic `renderScale`.
-}
edgeShaderEnabled : QualityTier -> Float -> Bool
edgeShaderEnabled tier renderScale =
    tier == High && renderScale >= 1.0


{-| Runtime frame-pressure monitor that counts frame hitches (`dtMs > 80`)
and sustained low render scale (`scale <= 0.70`) to trigger a proactive tier
step-down.
-}
type alias FrameMonitor =
    { hitches : Int
    , lowScaleSeconds : Float
    , cooldownSeconds : Float
    }


{-| Fresh frame monitor state.
-}
initMonitor : FrameMonitor
initMonitor =
    { hitches = 0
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


lowScaleThreshold : Float
lowScaleThreshold =
    0.7


lowScaleWindowSeconds : Float
lowScaleWindowSeconds =
    4.0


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
                nextHitches : Int
                nextHitches =
                    if dtMs > hitchThresholdMs then
                        monitor.hitches + 1

                    else
                        monitor.hitches

                nextLowScale : Float
                nextLowScale =
                    if renderScale <= lowScaleThreshold then
                        monitor.lowScaleSeconds + dtSec

                    else
                        max 0 (monitor.lowScaleSeconds - dtSec * 0.5)
            in
            if nextHitches >= hitchCountLimit || nextLowScale >= lowScaleWindowSeconds then
                ( { hitches = 0
                  , lowScaleSeconds = 0
                  , cooldownSeconds = stepDownCooldownSeconds
                  }
                , True
                )

            else
                ( { monitor
                    | hitches = nextHitches
                    , lowScaleSeconds = nextLowScale
                  }
                , False
                )
