module Game.GraphicsLoss exposing
    ( Graphics
    , canvasEvents
    , canvasKey
    , gaveUp
    , init
    , lost
    , maxRetries
    , restored
    , retryMs
    , tick
    )

{-| Self-restoring WebGL context bookkeeping for the active play/race view.

Canvases marked `data-webgl-recovery="self"` handle `webglcontextlost` and
`webglcontextrestored` themselves instead of letting `webgl-recovery.js` reload
the page. While `lost`, gameplay pauses; on `restored`, or after `retryMs` of
waiting (at most `maxRetries` times), `generation` increments so `Html.Keyed`
mounts a fresh `<canvas>` (`canvasKey`) that re-uploads its meshes. Once
retries are exhausted, `gaveUp` indicates the game should offer an exit back
to the menu/garage/shipyard.

-}

import Html exposing (Attribute)
import Html.Attributes as Attr
import Html.Events as Events
import Json.Decode as Decode


{-| Whether the context is `lost`, the canvas `generation`, the time (ms)
it has been lost since the last fresh canvas (`lostMs`), and the fresh
canvases made for it (`retries`).
-}
type alias Graphics =
    { lost : Bool
    , generation : Int
    , lostMs : Float
    , retries : Int
    }


{-| A view's first canvas, with a healthy WebGL context.
-}
init : Graphics
init =
    { lost = False, generation = 0, lostMs = 0, retries = 0 }


{-| How long (ms) the context may stay lost before the canvas is recreated.
-}
retryMs : Float
retryMs =
    5000


{-| How many times the canvas is recreated before giving up.
-}
maxRetries : Int
maxRetries =
    3


{-| The context stayed lost through every retry.
-}
gaveUp : Graphics -> Bool
gaveUp g =
    g.lost && g.retries >= maxRetries && g.lostMs >= retryMs


{-| The canvas reported its context lost (`webglcontextlost`): the wait starts
again, keeping the retries made so far. Once given up, it stays so.
-}
lost : Graphics -> Graphics
lost g =
    if gaveUp g then
        g

    else
        { g | lost = True, lostMs = 0 }


{-| The browser restored the context (`webglcontextrestored`). A new generation
makes Elm draw on a fresh canvas, and the retries start over.
-}
restored : Graphics -> Graphics
restored g =
    { lost = False, generation = g.generation + 1, lostMs = 0, retries = 0 }


{-| Lost-time bookkeeping for one animation frame (ms): nothing while healthy;
otherwise count up, and at `retryMs` recreate the canvas unless retries are
exhausted.
-}
tick : Float -> Graphics -> Graphics
tick dtMs g =
    if not g.lost || gaveUp g then
        g

    else if g.lostMs + dtMs < retryMs then
        { g | lostMs = g.lostMs + dtMs }

    else if g.retries < maxRetries then
        { g | generation = g.generation + 1, retries = g.retries + 1, lostMs = 0, lost = False }

    else
        { g | lostMs = retryMs }


{-| The `Html.Keyed` key of the canvas for `prefix` and the current generation.
-}
canvasKey : String -> Graphics -> String
canvasKey prefix g =
    prefix ++ "-" ++ String.fromInt g.generation


{-| Canvas attributes for self-restoring WebGL views: marks the canvas
`data-webgl-recovery="self"` and listens for `webglcontextlost` (preventing
default) and `webglcontextrestored` only while the canvas is still connected
to the DOM (`webgl-release.js` detaches old canvases before losing their
context).
-}
canvasEvents : { onLost : msg, onRestored : msg } -> List (Attribute msg)
canvasEvents msgs =
    [ Attr.attribute "data-webgl-recovery" "self"
    , Events.preventDefaultOn "webglcontextlost" (onShownCanvas ( msgs.onLost, True ))
    , Events.on "webglcontextrestored" (onShownCanvas msgs.onRestored)
    ]


onShownCanvas : a -> Decode.Decoder a
onShownCanvas value =
    Decode.oneOf
        [ Decode.at [ "target", "isConnected" ] Decode.bool
        , Decode.succeed True
        ]
        |> Decode.andThen
            (\shown ->
                if shown then
                    Decode.succeed value

                else
                    Decode.fail "canvas already left the page"
            )
