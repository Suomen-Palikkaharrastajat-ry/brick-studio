module Lib (Finish (..), LDrawColor (..), parseLdConfig, generateColorDataModule, generateElmModule) where

import Control.Monad (when)
import Data.Bifunctor (second)
import Data.Maybe (mapMaybe)
import Data.Set (Set)
import Data.Set qualified as Set
import Data.Text (Text)
import Data.Text qualified as Text
import Data.Text.IO qualified as Text
import Data.Text.Read qualified as Text
import Numeric (showFFloat)
import System.Directory (doesFileExist)
import System.FilePath ((</>))

-- ── LDraw color table ─────────────────────────────────────────────────────────

data LDrawColor = LDrawColor
    { colorCode :: Int
    , colorName :: Text
    , colorR :: Float
    , colorG :: Float
    , colorB :: Float
    , colorAlpha :: Float
    , colorFinish :: Finish
    }
    deriving (Show)

-- The surface finish of an LDraw colour, as the path tracer's materials see it.
-- The constructor names are also the Elm constructors of `LDraw.ColorData.Finish`.
data Finish
    = Solid
    | Transparent
    | Chrome
    | Metal
    | Pearl
    | Rubber
    | Glitter
    | Speckle
    deriving (Show, Eq, Bounded, Enum)

-- Colours are read from the official LDraw configuration file that ships with
-- the synced LDraw assets, rather than being maintained by hand here. That file
-- carries all 300+ official codes; a hand-kept subset silently rendered every
-- unlisted code as magenta.
ldConfigPath :: FilePath
ldConfigPath = "ldraw/LDConfig.ldr"

-- Parse `0 !COLOUR <Name> CODE <n> VALUE #RRGGBB [EDGE ...] [ALPHA 0-255] ...`
-- lines. Keyword order after the name is not fixed, so each keyword is located
-- by scanning the token list rather than by position.
parseLdConfig :: FilePath -> IO [LDrawColor]
parseLdConfig path = do
    exists <- doesFileExist path
    if not exists
        then
            fail ("generator: LDraw colour config not found at " <> path)
        else do
            contents <- Text.readFile path
            let colors = mapMaybe parseColorLine (Text.lines contents)
            if null colors
                then
                    fail ("generator: no !COLOUR definitions found in " <> path)
                else
                    pure colors

parseColorLine :: Text -> Maybe LDrawColor
parseColorLine line =
    case Text.words line of
        ("0" : "!COLOUR" : name : rest) -> do
            code <- keywordValue "CODE" rest >>= readInt
            (r, g, b) <- keywordValue "VALUE" rest >>= parseHexRgb
            let alphaByte = keywordValue "ALPHA" rest >>= readInt
                alpha =
                    case alphaByte of
                        Just a -> fromIntegral a / 255
                        Nothing -> 1.0
            Just (LDrawColor code name r g b alpha (finishOf alphaByte rest))
        _ ->
            Nothing

-- The finish a `!COLOUR` line declares, from the keywords after its name. A
-- surface keyword (CHROME, METAL, PEARLESCENT, RUBBER) wins, then MATERIAL
-- GLITTER or SPECKLE, then an ALPHA below 255 is Transparent. Anything else is
-- Solid, which includes MATERIAL FABRIC and CANVAS. Translucent glitter keeps
-- its GLITTER finish; the snapshot falls back to the alpha for it.
finishOf :: Maybe Int -> [Text] -> Finish
finishOf alphaByte tokens
    | "CHROME" `elem` tokens = Chrome
    | "METAL" `elem` tokens || "MATTE_METALLIC" `elem` tokens = Metal
    | "PEARLESCENT" `elem` tokens = Pearl
    | "RUBBER" `elem` tokens = Rubber
    | keywordValue "MATERIAL" tokens == Just "GLITTER" = Glitter
    | keywordValue "MATERIAL" tokens == Just "SPECKLE" = Speckle
    | maybe False (< 255) alphaByte = Transparent
    | otherwise = Solid

-- The token immediately following `keyword`, if present.
keywordValue :: Text -> [Text] -> Maybe Text
keywordValue keyword tokens =
    case dropWhile (/= keyword) tokens of
        (_ : value : _) -> Just value
        _ -> Nothing

readInt :: Text -> Maybe Int
readInt text =
    case Text.decimal text of
        Right (value, rest) | Text.null rest -> Just value
        _ -> Nothing

parseHexRgb :: Text -> Maybe (Float, Float, Float)
parseHexRgb value = do
    digits <- Text.stripPrefix "#" value
    if Text.length digits /= 6
        then
            Nothing
        else do
            r <- hexByte (Text.take 2 digits)
            g <- hexByte (Text.take 2 (Text.drop 2 digits))
            b <- hexByte (Text.take 2 (Text.drop 4 digits))
            pure (r, g, b)

hexByte :: Text -> Maybe Float
hexByte text =
    case Text.hexadecimal text of
        Right (value, rest) | Text.null rest -> Just (fromIntegral (value :: Int) / 255)
        _ -> Nothing

-- ── Gear data ─────────────────────────────────────────────────────────────────

data GearSpec = GearSpec
    { gearFile :: Text
    , gearTeeth :: Int
    , gearPitchRadius :: Float
    , gearKind :: Text
    , gearAxis :: Text
    , gearMotorCapable :: Bool
    , gearRotates :: Bool
    , gearHoles :: [(Text, Float, Float)]
    }
    deriving (Show)

-- Known gear parts with pitch radii in LDraw units (LDU).
-- Pitch radii: teeth × 1.25 LDU  (module M = 1 mm = 2.5 LDU, so r = teeth × M / 2)
knownGears :: [GearSpec]
knownGears =
    [ gear "3647.dat" 8 10.0 "SpurGear" "AxisZ" True True [axle 0 0]
    , gear "10928.dat" 8 10.0 "SpurGear" "AxisZ" True True [axle 0 0]
    , gear "11955.dat" 8 10.0 "SpurGear" "AxisZ" True True [axle 0 0]
    , gear "4019.dat" 16 20.0 "SpurGear" "AxisZ" True True [axle 0 0]
    , gear "94925.dat" 16 20.0 "SpurGear" "AxisZ" True True [axle 0 0]
    , gear "3648.dat" 24 30.0 "SpurGear" "AxisZ" True True (axle 0 0 : pinHoles24)
    , gear "3648b.dat" 24 30.0 "SpurGear" "AxisZ" True True (axle 0 0 : pinHoles24)
    , gear "3649.dat" 40 50.0 "SpurGear" "AxisZ" True True (axle 0 0 : axleHoles40 ++ pinHoles40)
    , gear "4716.dat" 1 10.0 "WormGear" "AxisZ" True True [axle 0 0]
    , gear "32905.dat" 1 10.0 "WormGear" "AxisZ" True True [axle 0 0]
    , gear "69778.dat" 12 15.0 "SpurGear" "AxisZ" True True [axle 0 0]
    , gear "32198.dat" 20 25.0 "BevelGear" "AxisZ" True True [axle 0 0]
    , gear "32198a.dat" 20 25.0 "BevelGear" "AxisZ" True True [axle 0 0]
    , gear "32269.dat" 20 25.0 "DoubleBevelGear" "AxisZ" True True [axle 0 0]
    , gear "32270.dat" 12 15.0 "DoubleBevelGear" "AxisZ" True True [axle 0 0]
    , gear "32498.dat" 36 45.0 "DoubleBevelGear" "AxisZ" True True [axle 0 0, axle 0 20, axle 0 (-20), pin 20 0, pin (-20) 0]
    , -- Knob wheel: four knobs at radius 22; meshes only with another knob
      -- wheel on a crossing axle (Gear.Detect.crossRequirement).
      gear "32072.dat" 4 22.0 "KnobWheel" "AxisZ" True True [axle 0 0]
    , gear "4143.dat" 14 17.5 "BevelGear" "AxisZ" True True [axle 0 0]
    , gear "6589.dat" 12 15.0 "BevelGear" "AxisZ" True True [axle 0 0]
    , gear "3650.dat" 24 30.0 "CrownGear" "AxisZ" True True [axle 0 0]
    , gear "3650b.dat" 24 30.0 "CrownGear" "AxisZ" True True [axle 0 0]
    , gear "3650c.dat" 24 30.0 "CrownGear" "AxisZ" True True [axle 0 0]
    , -- Turntables list no holes: `holes` are holes along the gear axis, and
      -- the turntables' pin holes run across it (18938: along X at
      -- (+-40, -20, {-20, 0, 20}); 99009 / 99010: along Z at (+-20, +-20, 0)).
      -- Their pins and axles come from the connection table (LDraw.Connectivity).
      gear "18938.dat" 60 75.0 "TurntableGear" "AxisY" True True []
    , -- 99009 is the stationary turntable base. It is recognized as a gear
      -- feature for catalog completeness and connectivity, but is not a motor.
      gear "99009.dat" 28 35.0 "TurntableGear" "AxisY" False False []
    , gear "99010.dat" 28 35.0 "TurntableGear" "AxisY" True True []
    ]
  where
    gear = GearSpec
    axle x y = ("AxleHole", x, y)
    pin x y = ("PinHole", x, y)
    pinHoles24 = map (uncurry pin) [(10, 10), (-10, 10), (-10, -10), (10, -10)]
    axleHoles40 = map (uncurry axle) [(0, 20), (0, -20), (20, 0), (-20, 0)]
    pinHoles40 = map (uncurry pin) [(10, 10), (-10, 10), (-10, -10), (10, -10), (10, 30), (-10, 30), (10, -30), (-10, -30), (30, 10), (-30, 10), (30, -10), (-30, -10)]

knownExampleModels :: [(Text, Text)]
knownExampleModels =
    [ ("Car", "/ldraw/models/car.ldr")
    , ("Pyramid", "/ldraw/models/pyramid.ldr")
    , ("24T Gear", "/ldraw/parts/3648.dat")
    ]

-- ── Elm module generation ─────────────────────────────────────────────────────

generateElmModule :: IO Text
generateElmModule = do
    embeddedParts <- collectEmbeddedParts
    -- Without an LDraw library the embedded parts would silently come out empty.
    when (null embeddedParts) $
        fail ("generator: no embedded parts under any of " <> show ldrawRoots <> "; check out brick-catalog beside this repo and sync it")
    ldrawColors <- parseLdConfig ldConfigPath
    let lodParts = map (second simplifyPartText) embeddedParts
    pure $
        Text.unlines
            [ "module Data exposing (embeddedParts, exampleModels, gearParts, ldrawColors, lodParts, message, version)"
            , ""
            , ""
            , "import Dict exposing (Dict)"
            , "import Gear.Types exposing (GearAxis(..), GearHoleKind(..), GearKind(..))"
            , ""
            , ""
            , "message : String"
            , "message ="
            , "    " <> elmString "Palikkakehys"
            , ""
            , ""
            , "version : String"
            , "version ="
            , "    " <> elmString "0.1.0"
            , ""
            , ""
            , "-- LDraw color table: code -> { r, g, b, alpha } (values 0.0-1.0)"
            , "ldrawColors : Dict Int { r : Float, g : Float, b : Float, alpha : Float }"
            , "ldrawColors ="
            , "    Dict.fromList"
            , "        [ " <> Text.intercalate "\n        , " (map colorEntry ldrawColors)
            , "        ]"
            , ""
            , ""
            , "-- Embedded core gear parts and transitive dependencies"
            , "embeddedParts : Dict String String"
            , "embeddedParts ="
            , "    Dict.fromList"
            , "        [ " <> Text.intercalate "\n        , " (map embeddedPartEntry embeddedParts)
            , "        ]"
            , ""
            , ""
            , "-- Simplified LOD meshes for distant rendering"
            , "lodParts : Dict String String"
            , "lodParts ="
            , "    Dict.fromList"
            , "        [ " <> Text.intercalate "\n        , " (map embeddedPartEntry lodParts)
            , "        ]"
            , ""
            , ""
            , "-- Known gear parts and their explicit simulation metadata"
            , "gearParts : List { partFile : String, teeth : Int, pitchRadius : Float, kind : GearKind, axis : GearAxis, motorCapable : Bool, rotates : Bool, holes : List { kind : GearHoleKind, x : Float, y : Float } }"
            , "gearParts ="
            , "    [ " <> Text.intercalate "\n    , " (map gearEntry knownGears)
            , "    ]"
            , ""
            , ""
            , "-- Built-in model presets for quick testing"
            , "exampleModels : List { label : String, url : String }"
            , "exampleModels ="
            , "    [ " <> Text.intercalate "\n    , " (map exampleModelEntry knownExampleModels)
            , "    ]"
            ]

-- The simulator package renders through its own copy of the colour table, so it
-- gets the same generated data rather than a second hand-kept list that can
-- drift out of sync with Data.elm.
generateColorDataModule :: IO Text
generateColorDataModule = do
    ldrawColors <- parseLdConfig ldConfigPath
    pure $
        Text.unlines
            [ "module LDraw.ColorData exposing (Finish(..), colorNames, colorTable, finishFor)"
            , ""
            , "{-| LDraw colour code → RGBA and finish, generated from " <> Text.pack ldConfigPath <> "."
            , ""
            , "Do not edit by hand — run `make generate`."
            , ""
            , "-}"
            , ""
            , "import Dict exposing (Dict)"
            , ""
            , ""
            , "{-| The surface finish of a colour, as the path tracer's materials see it:"
            , "plastic, transparent, chrome, metal, pearlescent paint, rubber, and the"
            , "glitter and speckle plastics."
            , "-}"
            , "type Finish"
            , "    = Solid"
            , "    | Transparent"
            , "    | Chrome"
            , "    | Metal"
            , "    | Pearl"
            , "    | Rubber"
            , "    | Glitter"
            , "    | Speckle"
            , ""
            , ""
            , "{-| Every official LDraw colour, as linear RGBA in [0.0, 1.0]."
            , "-}"
            , "colorTable : Dict Int { r : Float, g : Float, b : Float, alpha : Float }"
            , "colorTable ="
            , "    Dict.fromList"
            , "        [ " <> Text.intercalate "\n        , " (map colorEntry ldrawColors)
            , "        ]"
            , ""
            , ""
            , "{-| The finish of an LDraw colour code. Codes that are not in the table"
            , "(16, 24 and the rest) are plain `Solid`."
            , "-}"
            , "finishFor : Int -> Finish"
            , "finishFor code ="
            , "    Dict.get code finishTable |> Maybe.withDefault Solid"
            , ""
            , ""
            , "finishTable : Dict Int Finish"
            , "finishTable ="
            , "    Dict.fromList"
            , "        [ " <> Text.intercalate "\n        , " (map finishEntry ldrawColors)
            , "        ]"
            , ""
            , ""
            , "{-| Every official LDraw colour's name, as LDConfig spells it with the"
            , "underscores turned into spaces (\"Light Bluish Grey\")."
            , "-}"
            , "colorNames : Dict Int String"
            , "colorNames ="
            , "    Dict.fromList"
            , "        [ " <> Text.intercalate "\n        , " (map colorNameEntry ldrawColors)
            , "        ]"
            ]

finishEntry :: LDrawColor -> Text
finishEntry c =
    "( " <> Text.pack (show (colorCode c)) <> ", " <> Text.pack (show (colorFinish c)) <> " )"

colorNameEntry :: LDrawColor -> Text
colorNameEntry c =
    "( " <> Text.pack (show (colorCode c)) <> ", " <> elmString (Text.replace "_" " " (colorName c)) <> " )"

colorEntry :: LDrawColor -> Text
colorEntry c =
    "( "
        <> Text.pack (show (colorCode c))
        <> ", { r = "
        <> showF (colorR c)
        <> ", g = "
        <> showF (colorG c)
        <> ", b = "
        <> showF (colorB c)
        <> ", alpha = "
        <> showF (colorAlpha c)
        <> " } )"

gearEntry :: GearSpec -> Text
gearEntry g =
    "{ partFile = "
        <> elmString (gearFile g)
        <> ", teeth = "
        <> Text.pack (show (gearTeeth g))
        <> ", pitchRadius = "
        <> showF (gearPitchRadius g)
        <> ", kind = "
        <> gearKind g
        <> ", axis = "
        <> gearAxis g
        <> ", motorCapable = "
        <> (if gearMotorCapable g then "True" else "False")
        <> ", rotates = "
        <> (if gearRotates g then "True" else "False")
        <> ", holes = [ "
        <> Text.intercalate ", " (map gearHoleEntry (gearHoles g))
        <> " ]"
        <> " }"

gearHoleEntry :: (Text, Float, Float) -> Text
gearHoleEntry (kind, x, y) =
    "{ kind = " <> kind <> ", x = " <> showF x <> ", y = " <> showF y <> " }"

exampleModelEntry :: (Text, Text) -> Text
exampleModelEntry (label, url) =
    "{ label = "
        <> elmString label
        <> ", url = "
        <> elmString url
        <> " }"

embeddedPartEntry :: (Text, Text) -> Text
embeddedPartEntry (name, content) =
    "( "
        <> elmString name
        <> ", "
        <> elmString content
        <> " )"

showF :: Float -> Text
showF f =
    let s = showFFloat Nothing f ""
     in if '.' `elem` s then Text.pack s else Text.pack s <> ".0"

elmString :: Text -> Text
elmString value =
    "\"" <> Text.concatMap escapeChar value <> "\""

escapeChar :: Char -> Text
escapeChar char =
    case char of
        '"' -> "\\\""
        '\\' -> "\\\\"
        '\n' -> "\\n"
        '\r' -> "\\r"
        '\t' -> "\\t"
        _ -> Text.singleton char

embeddedRootParts :: [Text]
embeddedRootParts =
    [ "3647.dat"
    , "4019.dat"
    , "3648.dat"
    , "3649.dat"
    ]

collectEmbeddedParts :: IO [(Text, Text)]
collectEmbeddedParts =
    go Set.empty embeddedRootParts []
  where
    go :: Set Text -> [Text] -> [(Text, Text)] -> IO [(Text, Text)]
    go _ [] acc =
        pure (reverse acc)
    go visited (name : rest) acc
        | Set.member name visited =
            go visited rest acc
        | otherwise = do
            maybeContent <- readPartFile name
            let nextVisited = Set.insert name visited
            case maybeContent of
                Nothing ->
                    go nextVisited rest acc
                Just content ->
                    let deps = extractSubfileRefs content
                     in go nextVisited (deps ++ rest) ((name, content) : acc)

{- | The LDraw library roots searched for embedded parts, in order: a local
@ldraw/@ copy, the legacy viewer copy, then the sibling brick-catalog
checkout's @raw/@ (all a fresh workspace has).
-}
ldrawRoots :: [FilePath]
ldrawRoots =
    [ "ldraw"
    , "viewer-app/public/ldraw"
    , "../brick-catalog/raw"
    ]

readPartFile :: Text -> IO (Maybe Text)
readPartFile partName = do
    let namePath = Text.unpack partName
    let subdirs
            | "s/" `Text.isPrefixOf` partName = ["parts"]
            | "48/" `Text.isPrefixOf` partName = ["p"]
            | otherwise = ["parts", "p"]
    let candidates = [root </> subdir </> namePath | root <- ldrawRoots, subdir <- subdirs]
    existing <- firstExistingFile candidates
    case existing of
        Just path ->
            Just <$> Text.readFile path
        Nothing ->
            pure Nothing

firstExistingFile :: [FilePath] -> IO (Maybe FilePath)
firstExistingFile [] =
    pure Nothing
firstExistingFile (path : rest) = do
    exists <- doesFileExist path
    if exists
        then
            pure (Just path)
        else
            firstExistingFile rest

extractSubfileRefs :: Text -> [Text]
extractSubfileRefs content =
    mapMaybe subfileRefFromLine (Text.lines content)

subfileRefFromLine :: Text -> Maybe Text
subfileRefFromLine line =
    let tokens = Text.words line
     in case tokens of
            (lineType : _) | lineType /= "1" -> Nothing
            _ ->
                if length tokens >= 15
                    then
                        Just (normaliseName (last tokens))
                    else
                        Nothing

normaliseName :: Text -> Text
normaliseName =
    Text.toLower
        . Text.replace "\\" "/"
        . Text.strip

simplifyPartText :: Text -> Text
simplifyPartText content =
    let
        (_, kept) =
            foldl
                ( \(geomIx, acc) line ->
                    let
                        tokens =
                            Text.words line

                        maybeType =
                            case tokens of
                                t : _ ->
                                    Just t
                                [] ->
                                    Nothing
                     in
                        case maybeType of
                            Just "0" ->
                                (geomIx, line : acc)
                            Just "1" ->
                                -- Keep structural sub-file references intact.
                                (geomIx, line : acc)
                            Just "2" ->
                                if even geomIx
                                    then
                                        (geomIx + 1, line : acc)
                                    else
                                        (geomIx + 1, acc)
                            Just "3" ->
                                if even geomIx
                                    then
                                        (geomIx + 1, line : acc)
                                    else
                                        (geomIx + 1, acc)
                            Just "4" ->
                                if even geomIx
                                    then
                                        (geomIx + 1, line : acc)
                                    else
                                        (geomIx + 1, acc)
                            Just "5" ->
                                if even geomIx
                                    then
                                        (geomIx + 1, line : acc)
                                    else
                                        (geomIx + 1, acc)
                            _ ->
                                (geomIx, line : acc)
                )
                (0, [])
                (Text.lines content)
     in
        Text.unlines (reverse kept)
