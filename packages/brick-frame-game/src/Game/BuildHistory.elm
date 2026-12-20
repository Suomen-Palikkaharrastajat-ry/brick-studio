module Game.BuildHistory exposing
    ( Entry, History
    , empty, maxEntries, record, remove
    , entries, latest, member
    , toJson, fromJson
    , Session, emptySession, withHistory
    , markEdited, beginSession, setClock
    , recordIfChanged, pruneCode, mergePreviews
    )

{-| The build history of a game's vehicle editor (the ship editor of Brick
Sails, the car editor of Brick Racer): the last builds the player made, newest
first, kept in the browser so a reload, a closed tab or a discarded phone tab
does not lose them.

An entry holds the build as a build link (`code`, the same `#b/...` the game
shares, so it is restored with the game's own link decoder), the starter base
it stands on, its part count and when it was saved.

Entries are grouped by `session`: a save in the same session as the newest
entry replaces it (the autosave of the build being edited), a save in a new
session is added in front. The editor starts a new session at its boundaries
(opening, switching base, restoring an entry, a drawer tab change), so the
history keeps one entry per finished stretch of editing. The same build is
never listed twice, and only the newest `maxEntries` are kept.

`Session` bundles the history with the autosave clock, session id, debounce
revision, last saved build link, and rendered preview cache.

@docs Entry, History
@docs empty, maxEntries, record, remove
@docs entries, latest, member
@docs toJson, fromJson
@docs Session, emptySession, withHistory
@docs markEdited, beginSession, setClock
@docs recordIfChanged, pruneCode, mergePreviews

-}

import Dict exposing (Dict)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode


{-| One saved build: its build link, the id of its starter base (`""` when
none), how many parts it has, when it was saved (ms since the epoch) and the
editing session that saved it.
-}
type alias Entry =
    { code : String
    , base : String
    , parts : Int
    , savedAt : Int
    , session : Int
    }


{-| Saved builds, newest first.
-}
type History
    = History (List Entry)


{-| No builds yet.
-}
empty : History
empty =
    History []


{-| How many builds the history keeps.
-}
maxEntries : Int
maxEntries =
    20


{-| Save a build. An empty build link is not saved. An entry with the same
build is dropped first; then the build replaces the newest entry when that is
from the same session, else it goes in front. The oldest entries beyond
`maxEntries` are dropped.
-}
record : Entry -> History -> History
record entry (History list) =
    if String.isEmpty entry.code then
        History list

    else
        let
            others =
                List.filter (\e -> e.code /= entry.code) list

            rest =
                case others of
                    newest :: older ->
                        if newest.session == entry.session then
                            older

                        else
                            others

                    [] ->
                        []
        in
        History (List.take maxEntries (entry :: rest))


{-| Drop the entry with this build link.
-}
remove : String -> History -> History
remove code (History list) =
    History (List.filter (\e -> e.code /= code) list)


{-| The saved builds, newest first.
-}
entries : History -> List Entry
entries (History list) =
    list


{-| The newest saved build.
-}
latest : History -> Maybe Entry
latest (History list) =
    List.head list


{-| Whether this build link is saved.
-}
member : String -> History -> Bool
member code (History list) =
    List.any (\e -> e.code == code) list


{-| The history as JSON text, for localStorage.
-}
toJson : History -> String
toJson (History list) =
    Encode.encode 0
        (Encode.object
            [ ( "version", Encode.int 1 )
            , ( "entries", Encode.list encodeEntry list )
            ]
        )


encodeEntry : Entry -> Encode.Value
encodeEntry e =
    Encode.object
        [ ( "code", Encode.string e.code )
        , ( "base", Encode.string e.base )
        , ( "parts", Encode.int e.parts )
        , ( "savedAt", Encode.int e.savedAt )
        , ( "session", Encode.int e.session )
        ]


{-| Read the history saved by `toJson`. Anything unreadable (no saved
history, another format, a damaged entry) gives what can be read: an empty
history, or the readable entries, still bounded and without repeats.
-}
fromJson : String -> History
fromJson json =
    case Decode.decodeString (Decode.field "entries" (Decode.list (Decode.maybe entryDecoder))) json of
        Ok found ->
            List.filterMap identity found
                |> firstOfEach
                |> List.take maxEntries
                |> History

        Err _ ->
            empty


{-| Keep the first entry of each build link, in order.
-}
firstOfEach : List Entry -> List Entry
firstOfEach list =
    List.foldl
        (\e acc ->
            if List.any (\x -> x.code == e.code) acc then
                acc

            else
                e :: acc
        )
        []
        list
        |> List.reverse


entryDecoder : Decoder Entry
entryDecoder =
    Decode.map5 Entry
        (Decode.field "code" Decode.string)
        (Decode.oneOf [ Decode.field "base" Decode.string, Decode.succeed "" ])
        (Decode.oneOf [ Decode.field "parts" Decode.int, Decode.succeed 0 ])
        (Decode.oneOf [ Decode.field "savedAt" Decode.int, Decode.succeed 0 ])
        (Decode.oneOf [ Decode.field "session" Decode.int, Decode.succeed 0 ])
        |> Decode.andThen
            (\e ->
                if String.isEmpty e.code then
                    Decode.fail "empty build"

                else
                    Decode.succeed e
            )


{-| Combined autosave session, history, debounce revision, and preview cache
for a game's vehicle editor.
-}
type alias Session =
    { history : History
    , clock : Int
    , session : Maybe Int
    , lastSession : Int
    , revision : Int
    , savedCode : String
    , previews : Dict String String
    }


{-| Empty autosave session with no saved history or previews.
-}
emptySession : Session
emptySession =
    { history = empty
    , clock = 0
    , session = Nothing
    , lastSession = 0
    , revision = 0
    , savedCode = ""
    , previews = Dict.empty
    }


{-| Replace the history stored inside a `Session`.
-}
withHistory : History -> Session -> Session
withHistory nextHistory state =
    { state | history = nextHistory }


{-| Increment the edit revision and return `( newRevision, updatedSession )`
for scheduling a debounced autosave.
-}
markEdited : Session -> ( Int, Session )
markEdited state =
    let
        nextRev : Int
        nextRev =
            state.revision + 1
    in
    ( nextRev, { state | revision = nextRev } )


{-| End the active editing session so the next save starts a new history entry.
-}
beginSession : Session -> Session
beginSession state =
    { state | session = Nothing }


{-| Update the session clock (milliseconds since the epoch).
-}
setClock : Int -> Session -> Session
setClock now state =
    { state | clock = now }


{-| Save a build snapshot into the session history if `code` is non-empty and
differs from `savedCode`.

Allocates `lastSession + 1` when `session` is `Nothing`. Returns
`( True, updated )` when the stored history changed, or `( False, updated )`
when skipped or unchanged.

-}
recordIfChanged : { code : String, base : String, parts : Int, now : Int } -> Session -> ( Bool, Session )
recordIfChanged input state =
    if String.isEmpty input.code || input.code == state.savedCode then
        ( False, state )

    else
        let
            sessionId : Int
            sessionId =
                case state.session of
                    Just id ->
                        id

                    Nothing ->
                        state.lastSession + 1

            saved : History
            saved =
                record
                    { code = input.code
                    , base = input.base
                    , parts = input.parts
                    , savedAt = input.now
                    , session = sessionId
                    }
                    state.history

            next : Session
            next =
                { state
                    | history = saved
                    , clock = input.now
                    , session = Just sessionId
                    , lastSession = max sessionId state.lastSession
                    , savedCode = input.code
                }
        in
        ( saved /= state.history, next )


{-| Remove `code` from the session history and clear `savedCode` if it matched.
-}
pruneCode : String -> Session -> Session
pruneCode code state =
    { state
        | history = remove code state.history
        , savedCode =
            if state.savedCode == code then
                ""

            else
                state.savedCode
    }


{-| Merge rendered preview data URLs into the session preview cache, with new
entries replacing existing ones for the same key.
-}
mergePreviews : Dict String String -> Session -> Session
mergePreviews incoming state =
    { state | previews = Dict.union incoming state.previews }
