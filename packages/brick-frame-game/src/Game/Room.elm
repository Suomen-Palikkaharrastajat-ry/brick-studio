module Game.Room exposing
    ( RoomUpdate(..)
    , fromPort
    , isOwnLink
    , isRoomCode
    , scannedRoomCode
    )

{-| Shared multiplayer room update decoding and QR-scanned room-code
validation for the Brick Frame games.
-}

import Char
import Game.Multiplayer as Multiplayer exposing (RoomState)
import Game.QrShare as QrShare
import Json.Decode as Decode


{-| A room this page is in, no room, or an unreadable port payload.
-}
type RoomUpdate
    = InRoom RoomState
    | NoRoom
    | Unreadable


{-| Decode a `multiplayerRoomStateChanged` port payload. An empty `roomId`
becomes `NoRoom`.
-}
fromPort : Decode.Value -> RoomUpdate
fromPort raw =
    case Decode.decodeValue Multiplayer.decodeRoomState raw of
        Ok room ->
            if String.isEmpty (String.trim room.roomId) then
                NoRoom

            else
                InRoom room

        Err _ ->
            Unreadable


{-| Whether `code` is a valid 4..12 character alphanumeric room code.
-}
isRoomCode : String -> Bool
isRoomCode code =
    String.length code >= 4 && String.length code <= 12 && String.all Char.isAlphaNum code


{-| Whether `trimmed` has no host (`#...`) or has a host in `ownHosts`
(excluding userinfo `@` tricks).
-}
isOwnLink : List String -> String -> Bool
isOwnLink ownHosts trimmed =
    let
        lower : String
        lower =
            String.toLower trimmed

        withoutScheme : String
        withoutScheme =
            if String.startsWith "https://" lower then
                String.dropLeft 8 lower

            else if String.startsWith "http://" lower then
                String.dropLeft 7 lower

            else
                lower

        cutAt : String -> String -> String
        cutAt sep s =
            String.split sep s |> List.head |> Maybe.withDefault s

        authority : String
        authority =
            withoutScheme |> cutAt "/" |> cutAt "#" |> cutAt "?"

        host : String
        host =
            cutAt ":" authority
    in
    String.startsWith "#" trimmed
        || (not (String.contains "@" authority) && List.member host ownHosts)


{-| Extract a room code from a scanned QR string, accepting only bare room
codes (`4..12` alphanumeric chars) or `#room=`/`#join=` links on `ownHosts`.
Build links and other games' links are rejected.
-}
scannedRoomCode : List String -> QrShare.ScanConfig -> String -> Maybe String
scannedRoomCode ownHosts scanConfig raw =
    let
        trimmed : String
        trimmed =
            String.trim raw

        roomSegment : Maybe String
        roomSegment =
            trimmed
                |> String.split "#"
                |> List.concatMap (String.split "?")
                |> List.concatMap (String.split "&")
                |> List.filter
                    (\seg ->
                        let
                            lower : String
                            lower =
                                String.toLower (String.trim seg)
                        in
                        String.startsWith "room=" lower || String.startsWith "join=" lower
                    )
                |> List.head

        linkCode : String -> Maybe String
        linkCode seg =
            let
                code : String
                code =
                    String.split "=" seg |> List.drop 1 |> String.join "=" |> String.trim
            in
            if isRoomCode code then
                Just (Multiplayer.roomCodeFrom code)

            else
                Nothing
    in
    case QrShare.parseScanned scanConfig trimmed of
        Ok _ ->
            Nothing

        Err (QrShare.OtherGameLink _) ->
            Nothing

        Err QrShare.PlayLink ->
            Nothing

        Err _ ->
            if hasBuildSegment trimmed then
                Nothing

            else if isRoomCode trimmed then
                Just (Multiplayer.roomCodeFrom trimmed)

            else if isOwnLink ownHosts trimmed then
                roomSegment |> Maybe.andThen linkCode

            else
                Nothing


hasBuildSegment : String -> Bool
hasBuildSegment trimmed =
    trimmed
        |> String.split "#"
        |> List.drop 1
        |> List.concatMap (String.split "&")
        |> List.any
            (\seg ->
                let
                    lower : String
                    lower =
                        String.toLower (String.trim seg)
                in
                String.startsWith "b/" lower || String.startsWith "model=" lower
            )
