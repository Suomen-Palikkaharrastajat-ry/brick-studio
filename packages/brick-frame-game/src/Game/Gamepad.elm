module Game.Gamepad exposing
    ( Edges
    , Pad
    , State
    , empty
    , init
    , isConnected
    , noEdges
    , release
    , state
    , steer
    , update
    , walkBackward
    , walkForward
    )

{-| Shared gamepad state and rising-edge detector for Brick Frame games.

Targets standard W3C gamepads such as an Xbox Wireless Controller on macOS
Safari (`gamepad.js` normalizes sticks, analog triggers and buttons and emits
snapshots into `Game.Ports.gamepadState`).

-}


{-| Snapshot of one controller slot as sent from `gamepad.js`.
-}
type alias State =
    { slot : Int
    , connected : Bool
    , leftX : Float
    , leftY : Float
    , rightX : Float
    , rightY : Float
    , lt : Float
    , rt : Float
    , a : Bool
    , b : Bool
    , x : Bool
    , y : Bool
    , lb : Bool
    , rb : Bool
    , back : Bool
    , start : Bool
    , dpadUp : Bool
    , dpadDown : Bool
    , dpadLeft : Bool
    , dpadRight : Bool
    }


{-| Single-frame rising edges (`False -> True`) derived by `update`.
Analog triggers `lt` and `rt` use Schmitt-trigger hysteresis so holding a
trigger near the threshold never double-fires.
-}
type alias Edges =
    { a : Bool
    , b : Bool
    , x : Bool
    , y : Bool
    , lb : Bool
    , rb : Bool
    , lt : Bool
    , rt : Bool
    , back : Bool
    , start : Bool
    , dpadUp : Bool
    , dpadDown : Bool
    , dpadLeft : Bool
    , dpadRight : Bool
    }


{-| Stateful controller tracker storing the last snapshot and latched analog
trigger states for rising-edge detection.
-}
type Pad
    = Pad
        { state : State
        , ltDown : Bool
        , rtDown : Bool
        }


triggerPressThreshold : Float
triggerPressThreshold =
    0.45


triggerReleaseThreshold : Float
triggerReleaseThreshold =
    0.25


{-| Disconnected neutral snapshot for slot 0.
-}
empty : State
empty =
    { slot = 0
    , connected = False
    , leftX = 0.0
    , leftY = 0.0
    , rightX = 0.0
    , rightY = 0.0
    , lt = 0.0
    , rt = 0.0
    , a = False
    , b = False
    , x = False
    , y = False
    , lb = False
    , rb = False
    , back = False
    , start = False
    , dpadUp = False
    , dpadDown = False
    , dpadLeft = False
    , dpadRight = False
    }


{-| Initial disconnected controller tracker.
-}
init : Pad
init =
    Pad
        { state = empty
        , ltDown = False
        , rtDown = False
        }


{-| Record of `False` edges when no button or trigger newly pressed.
-}
noEdges : Edges
noEdges =
    { a = False
    , b = False
    , x = False
    , y = False
    , lb = False
    , rb = False
    , lt = False
    , rt = False
    , back = False
    , start = False
    , dpadUp = False
    , dpadDown = False
    , dpadLeft = False
    , dpadRight = False
    }


{-| Extract the latest `State` snapshot from a `Pad`.
-}
state : Pad -> State
state (Pad inner) =
    inner.state


{-| Whether this controller slot is currently connected.
-}
isConnected : Pad -> Bool
isConnected (Pad inner) =
    inner.state.connected


{-| Zero all held axes, triggers and buttons while preserving `slot` and
`connected` (used on window blur, tab hide, or WebGL context loss).
-}
release : Pad -> Pad
release (Pad inner) =
    Pad
        { state = { empty | slot = inner.state.slot, connected = inner.state.connected }
        , ltDown = False
        , rtDown = False
        }


clampState : State -> State
clampState s =
    { s
        | leftX = clamp -1.0 1.0 s.leftX
        , leftY = clamp -1.0 1.0 s.leftY
        , rightX = clamp -1.0 1.0 s.rightX
        , rightY = clamp -1.0 1.0 s.rightY
        , lt = clamp 0.0 1.0 s.lt
        , rt = clamp 0.0 1.0 s.rt
    }


nextTriggerDown : Bool -> Float -> Bool
nextTriggerDown wasDown value =
    if wasDown then
        value >= triggerReleaseThreshold

    else
        value >= triggerPressThreshold


{-| Fold a newly arrived `State` snapshot into `Pad`, returning the updated
tracker and single-frame rising edges.
-}
update : State -> Pad -> ( Pad, Edges )
update rawNext (Pad prev) =
    if not rawNext.connected then
        ( Pad
            { state = { empty | slot = rawNext.slot, connected = False }
            , ltDown = False
            , rtDown = False
            }
        , noEdges
        )

    else
        let
            next =
                clampState rawNext

            prevState =
                prev.state

            nextLtDown =
                nextTriggerDown prev.ltDown next.lt

            nextRtDown =
                nextTriggerDown prev.rtDown next.rt

            edges =
                { a = next.a && not prevState.a
                , b = next.b && not prevState.b
                , x = next.x && not prevState.x
                , y = next.y && not prevState.y
                , lb = next.lb && not prevState.lb
                , rb = next.rb && not prevState.rb
                , lt = nextLtDown && not prev.ltDown
                , rt = nextRtDown && not prev.rtDown
                , back = next.back && not prevState.back
                , start = next.start && not prevState.start
                , dpadUp = next.dpadUp && not prevState.dpadUp
                , dpadDown = next.dpadDown && not prevState.dpadDown
                , dpadLeft = next.dpadLeft && not prevState.dpadLeft
                , dpadRight = next.dpadRight && not prevState.dpadRight
                }
        in
        ( Pad
            { state = next
            , ltDown = nextLtDown
            , rtDown = nextRtDown
            }
        , edges
        )


{-| Analog steering value `-1.0` (left) .. `1.0` (right). D-Pad left/right
overrides the stick when held; returns `0.0` when disconnected.
-}
steer : State -> Float
steer s =
    if not s.connected then
        0.0

    else if s.dpadRight && not s.dpadLeft then
        1.0

    else if s.dpadLeft && not s.dpadRight then
        -1.0

    else
        clamp -1.0 1.0 s.leftX


{-| Whether the player is holding a walk-forward control while ashore (D-Pad Up,
Left Stick pushed up, or Right Trigger).
-}
walkForward : State -> Bool
walkForward s =
    s.connected && (s.dpadUp || s.leftY < -0.35 || s.rt >= 0.35)


{-| Whether the player is holding a walk-backward control while ashore (D-Pad
Down, Left Stick pulled down, or Left Trigger).
-}
walkBackward : State -> Bool
walkBackward s =
    s.connected && (s.dpadDown || s.leftY > 0.35 || s.lt >= 0.35)
