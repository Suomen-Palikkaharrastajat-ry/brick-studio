module Game.BuilderPad exposing
    ( RepeatSource(..), RepeatDir(..), GamepadRepeat
    , repeatInitialDelay, repeatInterval
    , heldDirection, edgeDirection, arm, tick
    , gridMove
    , cursorAttribute
    )

{-| Shared controller plumbing for the Brick Frame builders (Brick Play's
sandbox, Brick Racers' car editor and Brick Sails' ship editor).

Held `Left Stick` / `D-Pad` directions auto-repeat like a keyboard: one step on
the press, then after `repeatInitialDelay` one step every `repeatInterval`.
A repeat is only ever armed by a fresh press (`arm` with `edgeDirection`), so a
direction that is still held after a `Y` + direction turn, a tab switch or a
modal closing never starts moving the selection on its own.

`gridMove` walks a cursor through card grids split into titled sections (the
part catalog's categories, saved builds above starter hulls) so `Up` / `Down`
land on the card visually above or below, and `cursorAttribute` marks the
highlighted card so the gamepad runtime (`gamepad.js`) can scroll it into view.

@docs RepeatSource, RepeatDir, GamepadRepeat
@docs repeatInitialDelay, repeatInterval
@docs heldDirection, edgeDirection, arm, tick
@docs gridMove
@docs cursorAttribute

-}

import Game.Gamepad as Gamepad
import Html
import Html.Attributes as Attr


{-| Which control produced a direction: the analog Left Stick or the D-Pad.
-}
type RepeatSource
    = FromStick
    | FromDPad


{-| A held or newly pressed direction.
-}
type RepeatDir
    = RepeatLeft
    | RepeatRight
    | RepeatUp
    | RepeatDown


{-| An armed auto-repeat: the direction being held and the seconds until its
next step.
-}
type alias GamepadRepeat =
    { source : RepeatSource
    , dir : RepeatDir
    , remaining : Float
    }


{-| Seconds a direction must be held before it starts repeating.
-}
repeatInitialDelay : Float
repeatInitialDelay =
    0.32


{-| Seconds between repeated steps once repeating.
-}
repeatInterval : Float
repeatInterval =
    0.11


stickHoldThreshold : Float
stickHoldThreshold =
    0.55


{-| The direction currently held, the D-Pad winning over the Left Stick and the
stick's dominant axis deciding its direction.
-}
heldDirection : Gamepad.State -> Maybe ( RepeatSource, RepeatDir )
heldDirection pad =
    if pad.dpadLeft then
        Just ( FromDPad, RepeatLeft )

    else if pad.dpadRight then
        Just ( FromDPad, RepeatRight )

    else if pad.dpadUp then
        Just ( FromDPad, RepeatUp )

    else if pad.dpadDown then
        Just ( FromDPad, RepeatDown )

    else if max (abs pad.leftX) (abs pad.leftY) >= stickHoldThreshold then
        if abs pad.leftX >= abs pad.leftY then
            if pad.leftX < 0 then
                Just ( FromStick, RepeatLeft )

            else
                Just ( FromStick, RepeatRight )

        else if pad.leftY < 0 then
            Just ( FromStick, RepeatUp )

        else
            Just ( FromStick, RepeatDown )

    else
        Nothing


{-| The direction newly pressed this snapshot (D-Pad first, then Left Stick
flicks), if any.
-}
edgeDirection : Gamepad.Edges -> Maybe ( RepeatSource, RepeatDir )
edgeDirection edges =
    if edges.dpadLeft then
        Just ( FromDPad, RepeatLeft )

    else if edges.dpadRight then
        Just ( FromDPad, RepeatRight )

    else if edges.dpadUp then
        Just ( FromDPad, RepeatUp )

    else if edges.dpadDown then
        Just ( FromDPad, RepeatDown )

    else if edges.stickLeft then
        Just ( FromStick, RepeatLeft )

    else if edges.stickRight then
        Just ( FromStick, RepeatRight )

    else if edges.stickUp then
        Just ( FromStick, RepeatUp )

    else if edges.stickDown then
        Just ( FromStick, RepeatDown )

    else
        Nothing


{-| Arm the auto-repeat for a direction that was just pressed and stepped once.
-}
arm : ( RepeatSource, RepeatDir ) -> Maybe GamepadRepeat
arm ( source, dir ) =
    Just { source = source, dir = dir, remaining = repeatInitialDelay }


{-| Advance the auto-repeat by `dtSec` seconds: the next repeat state and the
direction to step this frame, if any.

A repeat only continues while it is armed (see `arm`) and a direction stays
held; releasing every direction disarms it. Switching to another held direction
restarts the delay for that direction, but nothing ever repeats when no press
armed it, so a direction still held from a `Y` + direction turn or across a tab
switch stays still until it is pressed again.

-}
tick : Float -> Gamepad.State -> Maybe GamepadRepeat -> ( Maybe GamepadRepeat, Maybe ( RepeatSource, RepeatDir ) )
tick dtSec pad current =
    case ( heldDirection pad, current ) of
        ( Nothing, _ ) ->
            ( Nothing, Nothing )

        ( Just _, Nothing ) ->
            ( Nothing, Nothing )

        ( Just ( source, dir ), Just rep ) ->
            if rep.source == source && rep.dir == dir then
                if rep.remaining - dtSec <= 0 then
                    ( Just { rep | remaining = repeatInterval }, Just ( source, dir ) )

                else
                    ( Just { rep | remaining = rep.remaining - dtSec }, Nothing )

            else
                ( arm ( source, dir ), Nothing )


{-| Move a cursor through a run of card grids laid out one after another
(`sections` lists how many cards each grid holds; every grid is `cols` wide).

`Left` / `Right` step one card and wrap around the whole run. `Up` / `Down`
keep the column and move to the row above or below, crossing into the
neighbouring section (and wrapping from the last section to the first) when
the cursor is on a section's first or last row; a short last row clamps to its
last card. Empty sections are skipped. Returns `0` when there are no cards.

-}
gridMove : Int -> List Int -> RepeatDir -> Int -> Int
gridMove rawCols rawSections dir rawCursor =
    let
        cols =
            max 1 rawCols

        sections =
            List.filter (\n -> n > 0) rawSections

        total =
            List.sum sections
    in
    if total <= 0 then
        0

    else
        let
            cursor =
                modBy total rawCursor
        in
        case dir of
            RepeatLeft ->
                modBy total (cursor - 1)

            RepeatRight ->
                modBy total (cursor + 1)

            RepeatUp ->
                verticalMove cols sections -1 cursor

            RepeatDown ->
                verticalMove cols sections 1 cursor


type alias Located =
    { index : Int
    , start : Int
    , size : Int
    }


locate : List Int -> Int -> Maybe Located
locate sections cursor =
    let
        go idx start rest =
            case rest of
                [] ->
                    Nothing

                size :: more ->
                    if cursor < start + size then
                        Just { index = idx, start = start, size = size }

                    else
                        go (idx + 1) (start + size) more
    in
    go 0 0 sections


sectionAt : List Int -> Int -> Located
sectionAt sections index =
    let
        sizes =
            List.take index sections
    in
    { index = index
    , start = List.sum sizes
    , size =
        sections
            |> List.drop index
            |> List.head
            |> Maybe.withDefault 0
    }


verticalMove : Int -> List Int -> Int -> Int -> Int
verticalMove cols sections step cursor =
    case locate sections cursor of
        Nothing ->
            cursor

        Just here ->
            let
                local =
                    cursor - here.start

                row =
                    local // cols

                col =
                    modBy cols local

                rows =
                    (here.size + cols - 1) // cols

                count =
                    List.length sections
            in
            if step > 0 && row + 1 < rows then
                here.start + min (here.size - 1) ((row + 1) * cols + col)

            else if step < 0 && row > 0 then
                here.start + (row - 1) * cols + col

            else
                let
                    next =
                        sectionAt sections (modBy count (here.index + step))

                    targetRow =
                        if step > 0 then
                            0

                        else
                            (next.size - 1) // cols
                in
                next.start + min (next.size - 1) (targetRow * cols + col)


{-| Mark the card under the controller cursor. The shared gamepad runtime
watches for this attribute and scrolls the card into view inside its drawer,
so a long catalog never leaves the cursor off-screen.
-}
cursorAttribute : Html.Attribute msg
cursorAttribute =
    Attr.attribute "data-gamepad-cursor" "true"
