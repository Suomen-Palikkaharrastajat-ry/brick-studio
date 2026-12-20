module Studio.StepTest exposing (suite)

{-| Unit tests for `Studio.Step`.
-}

import Expect
import I18n exposing (Language(..))
import LDraw.Document as Document
import Studio.Core as Core
import Studio.Step as Step exposing (StepSize(..))
import Test exposing (Test, describe, test)


emptyStudio : Core.Model
emptyStudio =
    Core.init
        { ldrawBase = ""
        , ldrawFallbackBase = ""
        , defaultModelUrl = ""
        , initialHash = ""
        , supportsPointerEvents = True
        , document = Document.empty
        , gridStep = Nothing
        , rotateStep = Nothing
        , snapDistance = Nothing
        , collisionMode = Nothing
        }
        |> Tuple.first


suite : Test
suite =
    describe "Studio.Step"
        [ test "steps returns exact horizontal and vertical LDU distances" <|
            \_ ->
                Expect.all
                    [ \_ -> Step.steps Stud |> Expect.equal { horizontal = 20, vertical = 24 }
                    , \_ -> Step.steps HalfStud |> Expect.equal { horizontal = 10, vertical = 8 }
                    , \_ -> Step.steps Bit |> Expect.equal { horizontal = 1, vertical = 1 }
                    ]
                    ()
        , test "all lists Stud, HalfStud, Bit in order" <|
            \_ ->
                Step.all |> Expect.equal [ Stud, HalfStud, Bit ]
        , test "cycle loops Stud -> HalfStud -> Bit -> Stud" <|
            \_ ->
                Expect.all
                    [ \_ -> Step.cycle Stud |> Expect.equal HalfStud
                    , \_ -> Step.cycle HalfStud |> Expect.equal Bit
                    , \_ -> Step.cycle Bit |> Expect.equal Stud
                    ]
                    ()
        , test "apply sets fineMove only for Bit" <|
            \_ ->
                Expect.all
                    [ \_ -> Core.fineMove (Step.apply Stud emptyStudio) |> Expect.equal False
                    , \_ -> Core.fineMove (Step.apply HalfStud emptyStudio) |> Expect.equal False
                    , \_ -> Core.fineMove (Step.apply Bit emptyStudio) |> Expect.equal True
                    , \_ -> Core.fineMove (Step.apply Stud (Step.apply Bit emptyStudio)) |> Expect.equal False
                    ]
                    ()
        , test "label returns 1, ½, and custom bit label" <|
            \_ ->
                Expect.all
                    [ \_ -> Step.label "1mm" Stud |> Expect.equal "1"
                    , \_ -> Step.label "1mm" HalfStud |> Expect.equal "½"
                    , \_ -> Step.label "1mm" Bit |> Expect.equal "1mm"
                    ]
                    ()
        , test "name and tip return localized strings" <|
            \_ ->
                Expect.all
                    [ \_ -> Step.name En Stud |> Expect.equal "Stud step"
                    , \_ -> Step.name Fi Stud |> Expect.equal "Nuppiliike"
                    , \_ -> Step.name En HalfStud |> Expect.equal "Half-stud step"
                    , \_ -> Step.name En Bit |> Expect.equal "Bit step"
                    , \_ -> String.isEmpty (Step.tip En Stud) |> Expect.equal False
                    , \_ -> String.isEmpty (Step.tip Fi Bit) |> Expect.equal False
                    ]
                    ()
        ]
