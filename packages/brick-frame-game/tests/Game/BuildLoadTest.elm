module Game.BuildLoadTest exposing (suite)

{-| Unit tests for `Game.BuildLoad` and `Game.Modal.loadBuildControls` /
`Game.Modal.loadBuildDialog`.
-}

import Expect
import Game.BuildLoad as BuildLoad exposing (InputError(..))
import Game.Modal as Modal
import Html.Attributes as Attr
import I18n exposing (Language(..))
import LDraw.Document as Document
import Test exposing (Test, describe, test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector


type Msg
    = Changed String
    | Submit
    | PasteClip
    | ScanQr
    | Upload
    | Copy
    | Close


sampleLdr : String
sampleLdr =
    "0 Name: test.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"


baseControls : Modal.LoadBuildLayout -> Modal.LoadBuildControlsConfig Msg
baseControls layout =
    { layout = layout
    , pasteText = ""
    , pasteError = Nothing
    , placeholder = "Paste link"
    , inputLabel = "Build link"
    , submitLabel = "Open"
    , pasteClipboardLabel = "Paste"
    , scanQrLabel = "Scan QR"
    , uploadFile = Nothing
    , copyLink = Nothing
    , hint = Nothing
    , onPasteTextChanged = Changed
    , onSubmitPaste = Submit
    , onPasteFromClipboard = PasteClip
    , onOpenQrScanner = ScanQr
    }


suite : Test
suite =
    describe "Game.BuildLoad"
        [ describe "decoding and encoding"
            [ test "empty input returns EmptyInput" <|
                \_ ->
                    BuildLoad.decodeBuild Nothing "   "
                        |> Expect.equal (Err EmptyInput)
            , test "raw LDraw parses placements as free building" <|
                \_ ->
                    BuildLoad.decodeDocument Nothing sampleLdr
                        |> Result.map (Document.mainPlacements >> List.length)
                        |> Expect.equal (Ok 1)
            , test "encodeDocumentLink round-trips through decodeBuild and decodeDocument" <|
                \_ ->
                    let
                        doc =
                            Document.parse sampleLdr

                        link =
                            BuildLoad.encodeDocumentLink doc
                    in
                    Expect.all
                        [ \_ -> String.startsWith "#b/" link |> Expect.equal True
                        , \_ ->
                            BuildLoad.decodeDocument Nothing ("https://rakenna.palikkaharrastajat.fi/" ++ link)
                                |> Result.map (Document.mainPlacements >> List.length)
                                |> Expect.equal (Ok 1)
                        , \_ ->
                            BuildLoad.decodeBuild Nothing ("https://rakenna.palikkaharrastajat.fi/#/play/ROOM1/b/" ++ String.dropLeft 3 link)
                                |> Result.map (.document >> Document.mainPlacements >> List.length)
                                |> Expect.equal (Ok 1)
                        ]
                        ()
            , test "text #model= URL strips game params" <|
                \_ ->
                    BuildLoad.decodeDocument Nothing "https://studio.palikkaharrastajat.fi/#map=test&model=1%204%200%200%200%201%200%200%200%201%200%200%200%201%203001.dat"
                        |> Result.map (Document.mainPlacements >> List.length)
                        |> Expect.equal (Ok 1)
            , test "text #parts= kit decodes with empty placements in decodeBuild and fails decodeDocument" <|
                \_ ->
                    let
                        hash =
                            "#parts=3001.dat:14:2"
                    in
                    Expect.all
                        [ \_ ->
                            BuildLoad.decodeBuild Nothing hash
                                |> Result.map (.inventory >> List.length)
                                |> Expect.equal (Ok 1)
                        , \_ ->
                            BuildLoad.decodeDocument Nothing hash
                                |> Expect.equal (Err NoPlacementsInModel)
                        ]
                        ()
            , test "invalid input returns InvalidInput" <|
                \_ ->
                    BuildLoad.decodeBuild Nothing "not a valid build"
                        |> Expect.equal (Err InvalidInput)
            , test "clipboard messages are localized in Fi and En" <|
                \_ ->
                    Expect.all
                        [ \_ -> String.isEmpty (BuildLoad.clipboardEmptyMessage Fi) |> Expect.equal False
                        , \_ -> String.isEmpty (BuildLoad.clipboardEmptyMessage En) |> Expect.equal False
                        , \_ -> Expect.notEqual (BuildLoad.clipboardErrorMessage En "denied") (BuildLoad.clipboardErrorMessage En "unsupported")
                        ]
                        ()
            ]
        , describe "Game.Modal.loadBuildControls"
            [ test "CompactBar renders 3 buttons in order: submit, clipboard, scan-qr" <|
                \_ ->
                    Modal.loadBuildControls (baseControls Modal.CompactBar)
                        |> Query.fromHtml
                        |> Query.findAll [ Selector.tag "button" ]
                        |> Expect.all
                            [ Query.count (Expect.equal 3)
                            , Query.index 0 >> Query.has [ Selector.attribute (Attr.attribute "data-testid" "paste-submit") ]
                            , Query.index 1 >> Query.has [ Selector.attribute (Attr.attribute "data-testid" "paste-clipboard") ]
                            , Query.index 2 >> Query.has [ Selector.attribute (Attr.attribute "data-testid" "scan-qr") ]
                            ]
            , test "StackedPanel renders optional upload/copy buttons and error" <|
                \_ ->
                    let
                        base =
                            baseControls Modal.StackedPanel
                    in
                    Modal.loadBuildDialog
                        { id = "load-modal"
                        , title = "Load build"
                        , closeLabel = "Close"
                        , onClose = Close
                        , controls =
                            { base
                                | uploadFile = Just { label = "Upload", onUpload = Upload }
                                , copyLink = Just { label = "Copy", onCopy = Copy }
                                , pasteError = Just "Bad link"
                            }
                        }
                        |> Query.fromHtml
                        |> Expect.all
                            [ Query.has [ Selector.attribute (Attr.attribute "data-testid" "load-build-dialog") ]
                            , Query.has [ Selector.attribute (Attr.attribute "data-testid" "upload-ldraw") ]
                            , Query.has [ Selector.attribute (Attr.attribute "data-testid" "copy-build-link") ]
                            , Query.has [ Selector.attribute (Attr.attribute "data-testid" "paste-error"), Selector.text "Bad link" ]
                            , Query.find [ Selector.attribute (Attr.attribute "data-testid" "paste-clipboard") ]
                                >> Event.simulate Event.click
                                >> Event.expect PasteClip
                            ]
            ]
        ]
