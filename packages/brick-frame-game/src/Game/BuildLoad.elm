module Game.BuildLoad exposing
    ( DecodedBuild
    , InputError(..)
    , clipboardEmptyMessage
    , clipboardErrorMessage
    , decodeBase64Payload
    , decodeBuild
    , decodeDocument
    , encodeDocumentLink
    , isRawLdrText
    )

{-| Shared build link, clipboard, and LDraw input codec for Brick Family apps
(`brick-racer`, `brick-sails`, `brick-city`, `brick-play`).

Decodes pre-inflated binary bytes, raw LDraw `.ldr`/`.mpd` text, binary
`#b/<base64url>` hashes (including `#/play/<room>/b/<base64url>`), and text
`#model=...&parts=...` URL hashes (stripping game-specific params like `map=`,
`track=`, `seed=`, `mode=`, `view=`, `garage`).

-}

import Base64
import Flate
import I18n exposing (Language(..))
import LDraw.Document as Document exposing (Document)
import Studio.HashPayload as HashPayload
import Studio.UrlPayload as UrlPayload


{-| Why a build link, pasted text, or LDraw input could not be opened.
-}
type InputError
    = EmptyInput
    | InvalidInput
    | NoPlacementsInModel


{-| A decoded build payload, ready for an app to validate against its own rules.
-}
type alias DecodedBuild =
    { document : Document
    , mode : HashPayload.Mode
    , inventory : List HashPayload.KitItem
    }


{-| True when the text looks like raw LDraw (`.ldr`/`.mpd`) rather than a URL
or hash fragment.
-}
isRawLdrText : String -> Bool
isRawLdrText text =
    String.lines text
        |> List.any
            (\line ->
                let
                    trimmed : String
                    trimmed =
                        String.trimLeft line
                in
                String.startsWith "1 " trimmed
                    || String.startsWith "0 FILE" trimmed
                    || String.startsWith "0 Name:" trimmed
                    || String.startsWith "11 " trimmed
            )


{-| Decode a raw base64url deflate-compressed `Studio.HashPayload` string.
-}
decodeBase64Payload : String -> Maybe HashPayload.Payload
decodeBase64Payload b64 =
    HashPayload.base64UrlToStandard b64
        |> Base64.toBytes
        |> Maybe.andThen Flate.inflate
        |> Maybe.andThen HashPayload.decode


{-| Encode a `Document` as a standalone free-building `#b/<base64url>` link.
-}
encodeDocumentLink : Document -> String
encodeDocumentLink doc =
    let
        payload : HashPayload.Payload
        payload =
            { mode = HashPayload.FreeBuilding
            , document = doc
            , kit = Nothing
            }
    in
    HashPayload.encode payload
        |> Flate.deflate
        |> Base64.fromBytes
        |> Maybe.map (HashPayload.standardToBase64Url >> (++) "#b/")
        |> Maybe.withDefault ""


{-| Decode a build payload from optional pre-decoded bytes or pasted/scanned
text. Succeeds when the decoded build has at least one placement or kit item.
-}
decodeBuild : Maybe (List Int) -> String -> Result InputError DecodedBuild
decodeBuild maybeBytes rawInput =
    case maybeBytes of
        Just bytes ->
            case HashPayload.decodeBytes bytes of
                Just payload ->
                    validateDecodedBuild (fromHashPayload payload)

                Nothing ->
                    Err InvalidInput

        Nothing ->
            let
                trimmed : String
                trimmed =
                    String.trim rawInput
            in
            if String.isEmpty trimmed then
                Err EmptyInput

            else if isRawLdrText trimmed then
                let
                    doc : Document
                    doc =
                        Document.parse trimmed
                in
                validateDecodedBuild
                    { document = doc
                    , mode = HashPayload.FreeBuilding
                    , inventory = []
                    }

            else
                case extractBinaryBase64 trimmed of
                    Just b64 ->
                        case decodeBase64Payload b64 of
                            Just payload ->
                                validateDecodedBuild (fromHashPayload payload)

                            Nothing ->
                                Err InvalidInput

                    Nothing ->
                        decodeTextHash trimmed


{-| Decode a build input strictly to a `Document` containing at least one main
placement (used by `brick-racer`, `brick-sails`, and `brick-city`).
-}
decodeDocument : Maybe (List Int) -> String -> Result InputError Document
decodeDocument maybeBytes rawInput =
    decodeBuild maybeBytes rawInput
        |> Result.andThen
            (\decoded ->
                if List.isEmpty (Document.mainPlacements decoded.document) then
                    Err NoPlacementsInModel

                else
                    Ok decoded.document
            )


{-| Localized message when the clipboard is empty.
-}
clipboardEmptyMessage : Language -> String
clipboardEmptyMessage lang =
    case lang of
        Fi ->
            "Leikepöytä on tyhjä."

        En ->
            "The clipboard is empty."


{-| Localized message for a `clipboardReadFailed` port reason.
-}
clipboardErrorMessage : Language -> String -> String
clipboardErrorMessage lang reason =
    case reason of
        "denied" ->
            case lang of
                Fi ->
                    "Selain esti leikepöydän lukemisen. Liitä linkki tekstikenttään."

                En ->
                    "Clipboard access was blocked. Paste the link into the text field instead."

        "unsupported" ->
            case lang of
                Fi ->
                    "Leikepöydän lukeminen ei ole tuettu tässä selaimessa. Liitä linkki tekstikenttään."

                En ->
                    "Reading the clipboard is not supported in this browser. Paste the link into the text field."

        _ ->
            case lang of
                Fi ->
                    "Leikepöydän lukeminen epäonnistui. Liitä linkki tekstikenttään."

                En ->
                    "Could not read the clipboard. Paste the link into the text field."


fromHashPayload : HashPayload.Payload -> DecodedBuild
fromHashPayload payload =
    { document = payload.document
    , mode = payload.mode
    , inventory = Maybe.withDefault [] payload.kit
    }


validateDecodedBuild : DecodedBuild -> Result InputError DecodedBuild
validateDecodedBuild decoded =
    if List.isEmpty (Document.mainPlacements decoded.document) && List.isEmpty decoded.inventory then
        Err NoPlacementsInModel

    else
        Ok decoded


extractBinaryBase64 : String -> Maybe String
extractBinaryBase64 input =
    case HashPayload.parseDirectBase64 input of
        Just b64 ->
            Just b64

        Nothing ->
            let
                fragment : String
                fragment =
                    HashPayload.extractFragment input
            in
            String.split "&" fragment
                |> List.filterMap extractReversePlayBinary
                |> List.head


extractReversePlayBinary : String -> Maybe String
extractReversePlayBinary segment =
    let
        trimmed : String
        trimmed =
            String.trim segment
    in
    case String.split "/" trimmed of
        "" :: "play" :: _ :: "b" :: b64 :: _ ->
            nonEmpty b64

        "play" :: _ :: "b" :: b64 :: _ ->
            nonEmpty b64

        _ ->
            Nothing


nonEmpty : String -> Maybe String
nonEmpty s =
    if String.isEmpty s then
        Nothing

    else
        Just s


decodeTextHash : String -> Result InputError DecodedBuild
decodeTextHash trimmed =
    let
        fragment : String
        fragment =
            stripGameParams (HashPayload.extractFragment trimmed)

        payload : UrlPayload.Payload
        payload =
            UrlPayload.decodeHash ("#" ++ fragment)

        doc : Document
        doc =
            payload.modelText
                |> Maybe.map Document.parse
                |> Maybe.withDefault Document.empty

        inventory : List HashPayload.KitItem
        inventory =
            List.map
                (\item -> { part = item.part, color = item.color, count = item.count })
                payload.parts

        mode : HashPayload.Mode
        mode =
            if payload.free then
                HashPayload.FreeBuilding

            else
                HashPayload.Puzzle
    in
    if payload.modelText == Nothing && not payload.partsListed then
        Err InvalidInput

    else
        validateDecodedBuild
            { document = doc
            , mode = mode
            , inventory = inventory
            }


stripGameParams : String -> String
stripGameParams fragment =
    String.split "&" fragment
        |> List.filter
            (\seg ->
                let
                    lower : String
                    lower =
                        String.toLower (String.trim seg)
                in
                not
                    (String.startsWith "map=" lower
                        || String.startsWith "track=" lower
                        || String.startsWith "seed=" lower
                        || String.startsWith "mode=" lower
                        || String.startsWith "view=" lower
                        || lower
                        == "garage"
                    )
            )
        |> String.join "&"
