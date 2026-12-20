module Studio.Step exposing (StepSize(..), all, steps, cycle, apply, label, name, tip)

{-| Shared nudge step presets for Brick Frame builders (`Stud`, `HalfStud`, and
`Bit`), keeping horizontal/vertical LDU distances, fine-move toggling, short
button labels, and localized accessibility strings in one place.

@docs StepSize, all, steps, cycle, apply, label, name, tip

-}

import I18n exposing (Language)
import Studio.Core as Core


{-| Step size of builder nudges.

  - `Stud`: 1 stud sideways (20 LDU), 1 brick vertically (24 LDU)
  - `HalfStud`: ½ stud sideways (10 LDU), 1 plate vertically (8 LDU)
  - `Bit`: 1 LDU on every axis with fine (non-snapping) movement enabled

-}
type StepSize
    = Stud
    | HalfStud
    | Bit


{-| All step sizes from coarsest to finest.
-}
all : List StepSize
all =
    [ Stud, HalfStud, Bit ]


{-| Horizontal and vertical nudge distances in LDU for a `StepSize`.
-}
steps : StepSize -> { horizontal : Float, vertical : Float }
steps size =
    case size of
        Stud ->
            { horizontal = 20, vertical = 24 }

        HalfStud ->
            { horizontal = 10, vertical = 8 }

        Bit ->
            { horizontal = 1, vertical = 1 }


{-| Cycle through `Stud -> HalfStud -> Bit -> Stud`.
-}
cycle : StepSize -> StepSize
cycle size =
    case size of
        Stud ->
            HalfStud

        HalfStud ->
            Bit

        Bit ->
            Stud


{-| Apply a `StepSize` to a `Studio.Core.Model`, updating both its nudge steps
and its fine-move flag (`Bit` enables fine movement).
-}
apply : StepSize -> Core.Model -> Core.Model
apply size =
    Core.setNudgeSteps (steps size) >> Core.setFineMove (size == Bit)


{-| Short label for compact step-size buttons (`"1"`, `"½"`, or `bitLabel`).
-}
label : String -> StepSize -> String
label bitLabel size =
    case size of
        Stud ->
            "1"

        HalfStud ->
            "½"

        Bit ->
            bitLabel


{-| Localized accessible name for a `StepSize`.
-}
name : Language -> StepSize -> String
name lang size =
    case size of
        Stud ->
            I18n.ringStudStep lang

        HalfStud ->
            I18n.ringHalfStudStep lang

        Bit ->
            I18n.ringBitStep lang


{-| Localized tooltip describing the LDU distances of a `StepSize`.
-}
tip : Language -> StepSize -> String
tip lang size =
    case size of
        Stud ->
            I18n.ringStudStepTip lang

        HalfStud ->
            I18n.ringHalfStudStepTip lang

        Bit ->
            I18n.ringBitStepTip lang
