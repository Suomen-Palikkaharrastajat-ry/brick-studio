module Game.QrShare exposing
    ( QrCode(..)
    , ScanConfig
    , ScanRejection(..)
    , maxQrLength
    , parseScanned
    , parseScannedForPlay
    , qrCode
    , shareUrl
    )

{-| Moving a build between devices by QR code: encodes a build link as a QR
code up to `maxQrLength` (QR v25 Low), and validates scanned build links while
turning away other games' links, Brick Play routes, room invitations, and
unrelated text (`parseScanned`).
-}

import QRCode


{-| Maximum link length drawn as a QR code: 1273 characters (version 25 Low).
-}
maxQrLength : Int
maxQrLength =
    1273


{-| The QR code of a link, or `TooLong` with its character count.
-}
type QrCode
    = QrReady QRCode.QRCode
    | TooLong Int


{-| Configuration for filtering scanned QR codes: `defaultShareBase` is the
fallback page URL, and `otherGameHosts` maps foreign game host prefixes (e.g.
`"pienajot."` or `"ohoi."`) to an identifier returned in `OtherGameLink`.
-}
type alias ScanConfig =
    { otherGameHosts : List ( String, String )
    }


{-| Why a scanned code is not opened as a build for this game.
-}
type ScanRejection
    = OtherGameLink String
    | PlayLink
    | RoomLink
    | NotABuildLink


{-| The page link of a build hash (`#b/...`) on `base`, falling back to
`defaultBase` when `base` is blank. Any old hash of `base` is dropped.
-}
shareUrl : String -> String -> String -> String
shareUrl defaultBase base hash =
    let
        page : String
        page =
            case String.split "#" (String.trim base) of
                first :: _ ->
                    first

                [] ->
                    ""
    in
    (if String.isEmpty page then
        defaultBase

     else
        page
    )
        ++ hash


{-| Encode `link` as a QR code at error correction level Low, unless it exceeds
`maxQrLength`.
-}
qrCode : String -> QrCode
qrCode link =
    let
        length : Int
        length =
            String.length link
    in
    if length > maxQrLength then
        TooLong length

    else
        case QRCode.fromStringWith QRCode.Low link of
            Ok code ->
                QrReady code

            Err _ ->
                TooLong length


{-| Extract `#b/...` or `#model=...` (stripping any `map=` segment) from a
scanned QR payload, or explain why it is not a build link for this game.
-}
parseScanned : ScanConfig -> String -> Result ScanRejection String
parseScanned config raw =
    let
        trimmed : String
        trimmed =
            String.trim raw

        lower : String
        lower =
            String.toLower trimmed
    in
    case hostOf lower of
        Just host ->
            case findOtherGame host config.otherGameHosts of
                Just tag ->
                    Err (OtherGameLink tag)

                Nothing ->
                    if String.startsWith "rakenna." host then
                        Err PlayLink

                    else
                        case String.indexes "#" trimmed of
                            i :: _ ->
                                fromFragment (String.dropLeft (i + 1) trimmed)

                            [] ->
                                Err NotABuildLink

        Nothing ->
            if String.startsWith "#" trimmed then
                fromFragment (String.dropLeft 1 trimmed)

            else
                fromFragment trimmed


findOtherGame : String -> List ( String, String ) -> Maybe String
findOtherGame host pairs =
    case pairs of
        [] ->
            Nothing

        ( prefix, tag ) :: rest ->
            if String.startsWith prefix host then
                Just tag

            else
                findOtherGame host rest


hostOf : String -> Maybe String
hostOf lower =
    let
        rest : Maybe String
        rest =
            if String.startsWith "https://" lower then
                Just (String.dropLeft 8 lower)

            else if String.startsWith "http://" lower then
                Just (String.dropLeft 7 lower)

            else
                Nothing

        cutAt : String -> String -> String
        cutAt sep s =
            String.split sep s |> List.head |> Maybe.withDefault s
    in
    rest |> Maybe.map (cutAt "/" >> cutAt "#" >> cutAt "?" >> cutAt ":")


fromFragment : String -> Result ScanRejection String
fromFragment fragment =
    let
        segments : List String
        segments =
            String.split "&" fragment |> List.map String.trim

        lowerSegments : List String
        lowerSegments =
            List.map String.toLower segments

        build : List String
        build =
            List.filter (\seg -> not (String.startsWith "map=" (String.toLower seg))) segments
    in
    if List.any (\seg -> String.startsWith "/play/" seg || String.startsWith "/watch/" seg || String.startsWith "/grid/" seg || String.startsWith "/game/" seg) lowerSegments then
        Err PlayLink

    else if List.any (\seg -> String.startsWith "room=" seg || String.startsWith "join=" seg) lowerSegments then
        Err RoomLink

    else
        case List.filter (\seg -> String.startsWith "b/" seg && isBase64Url (String.dropLeft 2 seg)) build of
            binary :: _ ->
                Ok ("#" ++ binary)

            [] ->
                if List.any (\seg -> String.startsWith "model=" seg && String.length seg > 6) build then
                    Ok ("#" ++ String.join "&" build)

                else
                    Err NotABuildLink


{-| Extract a build link for Brick Play from a scanned QR code. Unlike
`parseScanned` (used by the games), Brick Play accepts build links from any
host (including `rakenna.*`, `studio.*`, `pienajot.*`, `ohoi.*`, `kaupunki.*`)
as well as `#/play/:room/b/...` starter payloads, while still rejecting live
viewer (`/watch/`), host grid (`/grid/`), competition (`/game/`), room invites
(`room=` / `join=`), and unrelated text.
-}
parseScannedForPlay : String -> Result ScanRejection String
parseScannedForPlay raw =
    let
        trimmed : String
        trimmed =
            String.trim raw

        fragment : String
        fragment =
            case String.indexes "#" trimmed of
                i :: _ ->
                    String.dropLeft (i + 1) trimmed

                [] ->
                    trimmed

        segments : List String
        segments =
            String.split "&" fragment |> List.map String.trim

        lowerSegments : List String
        lowerSegments =
            List.map String.toLower segments

        build : List String
        build =
            List.filter (\seg -> not (String.startsWith "map=" (String.toLower seg))) segments
    in
    if List.any (\seg -> String.startsWith "/watch/" seg || String.startsWith "/grid/" seg || String.startsWith "/game/" seg) lowerSegments then
        Err PlayLink

    else if List.any (\seg -> String.startsWith "room=" seg || String.startsWith "join=" seg) lowerSegments then
        Err RoomLink

    else
        case List.filterMap extractPlayBinary build of
            binary :: _ ->
                Ok ("#b/" ++ binary)

            [] ->
                if List.any (\seg -> String.startsWith "model=" seg && String.length seg > 6) build then
                    Ok ("#" ++ String.join "&" build)

                else
                    Err NotABuildLink


extractPlayBinary : String -> Maybe String
extractPlayBinary seg =
    if String.startsWith "b/" seg then
        let
            b64 : String
            b64 =
                String.dropLeft 2 seg
        in
        if isBase64Url b64 then
            Just b64

        else
            Nothing

    else if String.startsWith "/play/" (String.toLower seg) then
        case String.split "/" seg of
            _ :: _ :: _ :: "b" :: b64 :: _ ->
                if isBase64Url b64 then
                    Just b64

                else
                    Nothing

            _ ->
                Nothing

    else
        Nothing


isBase64Url : String -> Bool
isBase64Url s =
    not (String.isEmpty s) && String.all (\c -> Char.isAlphaNum c || c == '-' || c == '_') s
