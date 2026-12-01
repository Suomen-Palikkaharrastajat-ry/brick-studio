module LDraw.Resolve exposing
    ( PartCache
    , PartStatus(..)
    , ResolverConfig
    , canUseBundle
    , defaultResolverConfig
    , fetchManifest
    , fetchPart
    , fetchPartPrimitive
    , initCache
    , isMpd
    , manifestDecoder
    , manifestUrl
    , markLoading
    , partCandidateUrls
    , pendingParts
    , resolverConfig
    , seedFromMpd
    , topLevelPartUrl
    , updateCache
    , withManifest
    )

{-| LDraw part library HTTP resolver.

Manages a session-scoped cache of fetched LDraw `.dat` files. Parts are
fetched from a configurable base directory and optional fallback.

Example bases:

  - `/ldraw` (local assets in Vite `public/ldraw`)
  - `https://catalog.palikkaharrastajat.fi/raw` (brick-catalog CDN)
  - `https://raw.githubusercontent.com/kulits/ldraw-parts/master/ldraw`
    (unofficial full-library mirror, only as an opt-in fallback)


## Directory structure on CDN

  - `parts/` — top-level named parts (e.g. `3001.dat`, `3647.dat`)
  - `parts/s/` — sub-parts (referenced as `s\stud4.dat` in LDraw files)
  - `p/` — geometric primitives (e.g. `stud.dat`, `1-4ring3.dat`)
  - `p/48/` — hi-res primitives (referenced as `48\stud.dat`)

For plain filenames the resolver tries `parts/<name>` and then `p/<name>`
across configured bases. Filenames with a path prefix (`s/`, `48/`) are
routed directly to `parts/` or `p/` as appropriate.

-}

import Dict exposing (Dict)
import Http
import Json.Decode as Decode
import LDraw.Parser as Parser
import LDraw.Types exposing (LDrawLine(..))
import Task exposing (Task)



-- ── Types ─────────────────────────────────────────────────────────────────────


{-| Loading state for a single part file.
-}
type PartStatus
    = Loading
    | Loaded (List LDrawLine)
    | Failed String


{-| Session-scoped cache. Keys are normalised filenames (lowercase, forward
slashes). Values track the loading state of each file.
-}
type alias PartCache =
    Dict String PartStatus


{-| Configures where part files are resolved from.

  - `primaryBase` is required and should point to a directory containing
    `parts/` and `p/` subdirectories (for example `/ldraw`).
  - `fallbackBase` is optional and is used when primary fetches fail.
  - `bundlesBase` is optional and points to pre-bundled MPD parts.

-}
type alias ResolverConfig =
    { primaryBase : String
    , fallbackBase : Maybe String
    , bundlesBase : Maybe String
    , manifest : Dict String String
    }



-- ── Public API ────────────────────────────────────────────────────────────────


{-| Empty cache — call once on app init. Can be pre-seeded with embedded parts.
-}
initCache : PartCache
initCache =
    Dict.empty


{-| Mark names as in-flight (`Loading`) so they are not re-queued.
-}
markLoading : List String -> PartCache -> PartCache
markLoading names cache =
    List.foldl
        (\name acc ->
            if Dict.member name acc then
                acc

            else
                Dict.insert name Loading acc
        )
        cache
        names


{-| Runtime default resolution strategy:

1.  Local synced assets mounted by Vite at `/ldraw`
2.  No fallback: a fallback base is opt-in, see `resolverConfig`

-}
defaultResolverConfig : ResolverConfig
defaultResolverConfig =
    { primaryBase = "/ldraw"
    , fallbackBase = Nothing
    , bundlesBase = Nothing
    , manifest = Dict.empty
    }


{-| Build a normalised resolver configuration from environment values.
If `primaryBase` ends with `/raw`, `bundlesBase` is automatically inferred as `.../bundles`.
-}
resolverConfig : String -> Maybe String -> ResolverConfig
resolverConfig primary fallback =
    let
        normPrimary =
            if String.trim primary == "" then
                defaultResolverConfig.primaryBase

            else
                normalizeBase primary

        inferredBundles =
            if String.endsWith "/raw" normPrimary then
                Just (String.dropRight 4 normPrimary ++ "/bundles")

            else
                Nothing
    in
    { primaryBase = normPrimary
    , fallbackBase =
        fallback
            |> Maybe.andThen
                (\value ->
                    if String.trim value == "" then
                        Nothing

                    else
                        Just (normalizeBase value)
                )
    , bundlesBase = inferredBundles
    , manifest = Dict.empty
    }


{-| Attach a loaded `library-manifest.json` dictionary to `ResolverConfig`.
When present, `partCandidateUrls` resolves known parts directly to their exact
path first instead of probing heuristic subdirectories.
-}
withManifest : Dict String String -> ResolverConfig -> ResolverConfig
withManifest manifest config =
    { config | manifest = manifest }


{-| Expected URL for `manifests/library-manifest.json` when `primaryBase` ends
with `/raw`.
-}
manifestUrl : ResolverConfig -> Maybe String
manifestUrl config =
    if String.endsWith "/raw" config.primaryBase then
        Just (String.dropRight 4 config.primaryBase ++ "/manifests/library-manifest.json")

    else
        Nothing


{-| Decode `library-manifest.json` (`Dict String String` mapping lowercase part
keys to relative paths under `raw/`).
-}
manifestDecoder : Decode.Decoder (Dict String String)
manifestDecoder =
    Decode.dict Decode.string


{-| Fetch `manifests/library-manifest.json` when `manifestUrl` is known.
-}
fetchManifest : ResolverConfig -> (Result Http.Error (Dict String String) -> msg) -> Cmd msg
fetchManifest config toMsg =
    case manifestUrl config of
        Just url ->
            Http.get
                { url = url
                , expect = Http.expectJson toMsg manifestDecoder
                }

        Nothing ->
            Cmd.none


{-| URL for a top-level model part using the primary base.

    topLevelPartUrl config "3647.dat"

-}
topLevelPartUrl : ResolverConfig -> String -> String
topLevelPartUrl config name =
    joinBase config.primaryBase ("parts/" ++ name)


{-| Pre-populate a cache from an MPD file's embedded sub-files.

    seedFromMpd mpdText existingCache

Splits the raw MPD text on `0 FILE <name>` markers, parses each section, and
inserts the results as `Loaded` entries. Existing cache entries are not
overwritten (MPD-embedded versions take lower priority than already-cached ones).

Returns the seeded cache and the name of the main (first) file so the caller
can extract its top-level lines.

-}
seedFromMpd : String -> PartCache -> ( PartCache, Maybe String )
seedFromMpd text cache =
    let
        sections =
            Parser.splitMpd text

        seeded =
            Dict.foldl
                (\name content acc ->
                    case Dict.get name acc of
                        Just (Loaded _) ->
                            acc

                        _ ->
                            Dict.insert name (Loaded (Parser.parseFile content)) acc
                )
                cache
                sections

        mainFile =
            case Parser.firstMpdFileName text of
                Just first ->
                    if Dict.member first sections then
                        Just first

                    else
                        Dict.keys sections |> List.head

                Nothing ->
                    Dict.keys sections |> List.head
    in
    ( seeded, mainFile )


{-| Whether the given text appears to be an MPD file.
-}
isMpd : String -> Bool
isMpd text =
    String.startsWith "0 FILE " text || Parser.isMpd text


{-| Check if a part name refers to a top-level model part (as opposed to a primitive or subpart).
Only top-level parts have pre-compiled MPD bundles.
-}
canUseBundle : String -> Bool
canUseBundle rawName =
    let
        norm =
            rawName
                |> String.replace "\\" "/"
                |> (\n ->
                        if String.startsWith "parts/" n then
                            String.dropLeft 6 n

                        else
                            n
                   )
    in
    if String.isEmpty norm then
        False

    else if String.startsWith "s/" norm || String.startsWith "p/" norm || String.startsWith "48/" norm || String.startsWith "8/" norm then
        False

    else if String.contains "/" norm then
        False

    else if isLikelyPrimitiveName norm then
        False

    else
        True


bundleUrl : String -> String -> String
bundleUrl base rawName =
    let
        cleanName =
            rawName
                |> String.replace "\\" "/"
                |> (\n ->
                        if String.startsWith "parts/" n then
                            String.dropLeft 6 n

                        else
                            n
                   )

        bundleFile =
            if String.endsWith ".dat" (String.toLower cleanName) then
                String.dropRight 4 cleanName ++ ".mpd"

            else if String.endsWith ".mpd" (String.toLower cleanName) then
                cleanName

            else
                cleanName ++ ".mpd"
    in
    if String.endsWith "/bundles" base then
        joinBase base bundleFile

    else
        joinBase (base ++ "/bundles") bundleFile


{-| Update the cache after a successful or failed fetch.
If the fetched text looks like an MPD, `seedFromMpd` is used to immediately store
all embedded subparts and primitives in the cache as `Loaded`.
-}
updateCache : String -> Result Http.Error String -> (String -> List LDrawLine) -> PartCache -> PartCache
updateCache name result parseFn cache =
    case result of
        Ok text ->
            if isMpd text then
                let
                    ( seededCache, _ ) =
                        seedFromMpd text cache

                    mainLines =
                        case Dict.get name seededCache of
                            Just (Loaded lines) ->
                                lines

                            _ ->
                                case Parser.firstMpdFileName text |> Maybe.andThen (\first -> Dict.get first seededCache) of
                                    Just (Loaded lines) ->
                                        lines

                                    _ ->
                                        parseFn text
                in
                Dict.insert name (Loaded mainLines) seededCache

            else
                Dict.insert name (Loaded (parseFn text)) cache

        Err err ->
            Dict.insert name (Failed (httpErrorToString err)) cache


{-| Collect the names of all sub-files referenced in `lines` that are not yet
in the cache (not loaded, loading, or failed). These need to be fetched.
-}
pendingParts : List LDrawLine -> PartCache -> List String
pendingParts lines cache =
    lines
        |> List.filterMap subFileName
        |> List.filter (\name -> not (Dict.member name cache))
        |> deduplicate


{-| Fetch a single part by name. The `toMsg` callback wraps the result into
your application's `Msg` type.

If `bundlesBase` is configured and the part is a top-level part (`canUseBundle`),
it tries fetching the self-contained MPD bundle first, falling back to individual
candidate files if the bundle fetch fails.

    fetchPart config "3647.dat" (\name result -> PartLoaded name result)

-}
fetchPart : ResolverConfig -> String -> (String -> Result Http.Error String -> msg) -> Cmd msg
fetchPart config name toMsg =
    let
        candidatesTask =
            partCandidateUrls config name
                |> fetchFirst

        norm =
            String.toLower (String.replace "\\" "/" (String.trim name))

        bundleAllowed =
            case Dict.get norm config.manifest of
                Just relPath ->
                    String.startsWith "parts/" relPath && not (String.startsWith "parts/s/" relPath)

                Nothing ->
                    canUseBundle name

        task =
            case config.bundlesBase of
                Just base ->
                    if bundleAllowed then
                        httpGet (bundleUrl base name)
                            |> Task.onError (\_ -> candidatesTask)

                    else
                        candidatesTask

                Nothing ->
                    candidatesTask
    in
    Task.attempt (toMsg name) task


{-| Fetch a part from the primitives directory (`p/`).
Call this as a fallback when `fetchPart` returns a 404.
-}
fetchPartPrimitive : ResolverConfig -> String -> (String -> Result Http.Error String -> msg) -> Cmd msg
fetchPartPrimitive config name toMsg =
    primitiveCandidateUrls config name
        |> fetchFirst
        |> Task.attempt (toMsg name)



-- ── Internal ──────────────────────────────────────────────────────────────────


partCandidateUrls : ResolverConfig -> String -> List String
partCandidateUrls config name =
    let
        norm =
            String.toLower (String.replace "\\" "/" (String.trim name))

        heuristicPaths =
            if String.startsWith "parts/" name || String.startsWith "p/" name then
                [ name ]

            else if String.startsWith "s/" name then
                [ "parts/" ++ name ]

            else if String.startsWith "48/" name || String.startsWith "8/" name then
                [ "p/" ++ name ]

            else if isLikelyPrimitiveName name then
                [ "p/" ++ name, "parts/" ++ name, "parts/s/" ++ name ]

            else
                [ "parts/" ++ name, "parts/s/" ++ name, "p/" ++ name ]

        relativePaths =
            case Dict.get norm config.manifest of
                Just exactPath ->
                    exactPath :: List.filter ((/=) exactPath) heuristicPaths

                Nothing ->
                    heuristicPaths
    in
    allBases config
        |> List.concatMap
            (\base ->
                relativePaths
                    |> List.map (\path -> joinBase base path)
            )


{-| Whether a bare reference is probably a primitive (`p/`) rather than a part.

Only an ordering hint: every candidate directory is still tried, so a wrong guess
costs an extra 404, never a missing part. The prefixes were checked against the
library — none of them starts a file in `parts/` — so primitives such as
`axleend2.dat` or the `t01i3333.dat` tori no longer cost two failed requests
(`parts/`, `parts/s/`) before `p/`.

A hyphen alone is a hint only when the name does not start with a part
number: `1-4cyli.dat` and `48-...` fractions are primitives, but
`92338-f1.dat` (listed under `parts/` in the catalog's
`manifests/library-manifest.json`) is a part, so it is probed under `parts/`
first instead of costing a `p/` 404.

-}
isLikelyPrimitiveName : String -> Bool
isLikelyPrimitiveName name =
    (String.contains "-" name && not (startsWithPartNumber name))
        || isLetterTwoDigitsLetter [ 't', 'r' ] name
        || isLetterDigit 'h' name
        || List.any
            (\prefix -> String.startsWith prefix name)
            [ "stud"
            , "ring"
            , "edge"
            , "cyli"
            , "cylo"
            , "cyl"
            , "disc"
            , "ndis"
            , "rin"
            , "con"
            , "chrd"
            , "tang"
            , "box"
            , "tooth"
            , "toot"
            , "connect"
            , "peghole"
            , "npeghol"
            , "stu"
            , "typest"
            , "axl"
            , "clh"
            , "clip"
            , "znap"
            , "wpin"
            , "tri"
            , "bush"
            , "fillet"
            , "filstud"
            , "logo"
            , "rect"
            , "joint"
            , "arm"
            , "mstud"
            , "zstud"
            , "hipstud"
            , "dhinge"
            , "ddoor"
            , "dtooth"
            , "dtrunc"
            , "dsnap"
            , "dnpeg"
            , "dconn"
            , "phandle"
            , "handle"
            , "fric"
            , "primo"
            , "slotm"
            , "ridge"
            , "bump"
            , "knob"
            , "empty"
            , "ribt"
            , "plug"
            , "duplo"
            , "duphandle"
            , "st4j"
            , "stx"
            , "steer"
            , "daxle"
            , "rail"
            , "beamhol"
            , "clikit"
            , "finger"
            ]


{-| `t01i3333`-style torus and `r04o1000`-style names: one of the given letters,
two digits, then a letter.
-}
isLetterTwoDigitsLetter : List Char -> String -> Bool
isLetterTwoDigitsLetter letters name =
    case String.toList (String.left 4 name) of
        [ first, d1, d2, kind ] ->
            List.member first letters && Char.isDigit d1 && Char.isDigit d2 && Char.isAlpha kind

        _ ->
            False


{-| Names that start with three or more digits, like `92338-f1.dat` or
`3001.dat`. Primitive fractions (`1-4`, `3-16`, `11-16`) never have more than
two digits before the hyphen.
-}
startsWithPartNumber : String -> Bool
startsWithPartNumber name =
    String.length (String.left 3 name |> String.filter Char.isDigit) == 3


{-| `h1`-style names: the given letter followed by a digit.
-}
isLetterDigit : Char -> String -> Bool
isLetterDigit letter name =
    case String.toList (String.left 2 name) of
        [ first, d ] ->
            first == letter && Char.isDigit d

        _ ->
            False


primitiveCandidateUrls : ResolverConfig -> String -> List String
primitiveCandidateUrls config name =
    allBases config
        |> List.map (\base -> joinBase base ("p/" ++ name))


allBases : ResolverConfig -> List String
allBases config =
    case config.fallbackBase of
        Just fallback ->
            [ config.primaryBase, fallback ]

        Nothing ->
            [ config.primaryBase ]


normalizeBase : String -> String
normalizeBase base =
    base
        |> String.trim
        |> stripTrailingSlash


stripTrailingSlash : String -> String
stripTrailingSlash value =
    if String.endsWith "/" value then
        stripTrailingSlash (String.dropRight 1 value)

    else
        value


joinBase : String -> String -> String
joinBase base path =
    base ++ "/" ++ path


fetchFirst : List String -> Task Http.Error String
fetchFirst urls =
    case urls of
        [] ->
            Task.fail (Http.BadBody "No part URLs configured")

        url :: rest ->
            httpGet url
                |> Task.onError
                    (\err ->
                        case rest of
                            [] ->
                                Task.fail err

                            _ ->
                                fetchFirst rest
                    )


httpGet : String -> Task Http.Error String
httpGet url =
    Http.task
        { method = "GET"
        , headers = []
        , url = url
        , body = Http.emptyBody
        , resolver =
            Http.stringResolver
                (\response ->
                    case response of
                        Http.BadUrl_ badUrl ->
                            Err (Http.BadUrl badUrl)

                        Http.Timeout_ ->
                            Err Http.Timeout

                        Http.NetworkError_ ->
                            Err Http.NetworkError

                        Http.BadStatus_ metadata _ ->
                            Err (Http.BadStatus metadata.statusCode)

                        Http.GoodStatus_ _ body ->
                            if looksLikeLDraw body then
                                Ok body

                            else
                                Err (Http.BadBody "Response was not LDraw content")
                )
        , timeout = Nothing
        }


looksLikeLDraw : String -> Bool
looksLikeLDraw body =
    body
        |> String.lines
        |> List.filter (\line -> String.trim line /= "")
        |> List.head
        |> Maybe.map isLDrawLineStart
        |> Maybe.withDefault False


isLDrawLineStart : String -> Bool
isLDrawLineStart line =
    case String.words line |> List.head of
        Just token ->
            List.member token [ "0", "1", "2", "3", "4", "5" ]

        Nothing ->
            False


subFileName : LDrawLine -> Maybe String
subFileName line =
    case line of
        SubFileRef { file } ->
            Just file

        _ ->
            Nothing


deduplicate : List String -> List String
deduplicate =
    List.foldl
        (\x ( seen, acc ) ->
            if List.member x seen then
                ( seen, acc )

            else
                ( x :: seen, x :: acc )
        )
        ( [], [] )
        >> Tuple.second
        >> List.reverse


httpErrorToString : Http.Error -> String
httpErrorToString err =
    case err of
        Http.BadUrl url ->
            "Bad URL: " ++ url

        Http.Timeout ->
            "Request timed out"

        Http.NetworkError ->
            "Network error"

        Http.BadStatus code ->
            "HTTP " ++ String.fromInt code

        Http.BadBody msg ->
            "Bad response body: " ++ msg
