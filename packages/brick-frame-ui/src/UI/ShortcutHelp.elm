module UI.ShortcutHelp exposing
    ( Config, view, viewWithLanguage, viewTouchWithLanguage
    , viewWithSections, viewTouchWithSections, section
    )

{-| The keyboard shortcut and touch controls reference dialog.

The rows come from the host (normally `Viewport.Shortcuts.helpRows`) so the text
cannot drift away from the bindings it documents.

It is a modal `role="dialog"` labelled by its title. The close button carries
the id `shortcut-help-close` so the host can move focus there on open.

Apps can append their own content after the shortcut groups with
`viewWithSections` / `viewTouchWithSections`; `section` renders a headed block
styled like a shortcut group.

@docs Config, view, viewWithLanguage, viewTouchWithLanguage
@docs viewWithSections, viewTouchWithSections, section

-}

import Html exposing (Html, button, dd, div, dl, dt, h2, h3, kbd, text)
import Html.Attributes as Attr
import Html.Events
import I18n exposing (Language(..))
import UI.Icon as Icon
import UI.Theme as Theme
import UI.Touch as Touch


{-| Groups of ( keys, description ) rows, and the message that closes the dialog.
-}
type alias Config msg =
    { rows : List ( String, List ( String, String ) )
    , onClose : msg
    }


{-| The keyboard shortcut reference with English defaults.
-}
view : Config msg -> Html msg
view =
    viewWithLanguage En


{-| The keyboard shortcut reference rendered in the given language.
-}
viewWithLanguage : Language -> Config msg -> Html msg
viewWithLanguage lang config =
    viewWithSections lang config []


{-| The keyboard shortcut reference with extra app-specific content appended
after the shortcut groups (and before the footnote).
-}
viewWithSections : Language -> Config msg -> List (Html msg) -> Html msg
viewWithSections lang config extra =
    viewDialog
        { title = I18n.shortcutsDialogTitle lang
        , closeLabel = I18n.shortcutsClose lang
        , closeTitle = I18n.shortcutsClose lang ++ " (Esc)"
        , footnote = I18n.shortcutsFootnote lang
        , rows = config.rows
        , onClose = config.onClose
        , extra = extra
        }


{-| The touch/mobile controls reference rendered in the given language.
-}
viewTouchWithLanguage : Language -> Config msg -> Html msg
viewTouchWithLanguage lang config =
    viewTouchWithSections lang config []


{-| The touch/mobile controls reference with extra app-specific content
appended after the control groups (and before the footnote).
-}
viewTouchWithSections : Language -> Config msg -> List (Html msg) -> Html msg
viewTouchWithSections lang config extra =
    viewDialog
        { title = I18n.touchHelpDialogTitle lang
        , closeLabel = I18n.shortcutsClose lang
        , closeTitle = I18n.shortcutsClose lang
        , footnote = I18n.touchHelpFootnote lang
        , rows = config.rows
        , onClose = config.onClose
        , extra = extra
        }


{-| A headed block of free-form content for `viewWithSections` /
`viewTouchWithSections`, styled like a shortcut group heading.
-}
section : String -> List (Html msg) -> Html msg
section heading body =
    div
        [ Attr.class "shortcut-help-section"
        , Attr.style "margin-top" "12px"
        , Attr.style "line-height" "1.5"
        ]
        (viewGroupHeading heading :: body)


viewDialog :
    { title : String
    , closeLabel : String
    , closeTitle : String
    , footnote : String
    , rows : List ( String, List ( String, String ) )
    , onClose : msg
    , extra : List (Html msg)
    }
    -> Html msg
viewDialog spec =
    div
        [ Attr.class "shortcut-help"
        , Attr.attribute "role" "dialog"
        , Attr.attribute "aria-modal" "true"
        , Attr.attribute "aria-labelledby" "shortcut-help-title"
        , Attr.style "position" "absolute"
        , Attr.style "top" "50%"

        -- Stretch between both edges and centre with auto margins: with
        -- left:50% the shrink-to-fit width was capped at half the container.
        , Attr.style "left" "0"
        , Attr.style "right" "0"
        , Attr.style "margin" "0 auto"
        , Attr.style "transform" "translateY(-50%)"
        , Attr.style "box-sizing" "border-box"
        , Attr.style "width" "min(720px, calc(100% - 16px))"
        , Attr.style "max-height" "calc(100% - 16px)"
        , Attr.style "overflow" "auto"
        , Attr.style "pointer-events" "auto"
        , Attr.style "background" Theme.panelSurface
        , Attr.style "color" Theme.textPrimary
        , Attr.style "border" ("1px solid " ++ Theme.borderDefault)
        , Attr.style "border-radius" "8px"
        , Attr.style "box-shadow" "0 10px 32px color-mix(in srgb, var(--color-brand) 16%, transparent)"
        , Attr.style "overflow-wrap" "break-word"
        ]
        [ viewStyles
        , div
            [ Attr.style "display" "flex"
            , Attr.style "align-items" "center"
            , Attr.style "justify-content" "space-between"
            , Attr.style "gap" "12px"
            , Attr.style "margin-bottom" "12px"
            ]
            [ h2
                [ Attr.id "shortcut-help-title"
                , Attr.style "margin" "0"
                , Attr.style "font-weight" "600"
                , Attr.style "font-size" "13px"
                ]
                [ text spec.title ]
            , button
                [ Attr.id "shortcut-help-close"
                , Html.Events.onClick spec.onClose
                , Touch.onTap spec.onClose
                , Attr.title spec.closeTitle
                , Attr.attribute "aria-label" spec.closeLabel
                , Attr.style "padding" "2px 4px"
                , Attr.style "background" "transparent"
                , Attr.style "color" Theme.textMuted
                , Attr.style "border" "none"
                , Attr.style "cursor" "pointer"
                , Attr.style "display" "flex"
                ]
                [ Icon.feather "x" ]
            ]
        , div [ Attr.class "shortcut-help-groups" ]
            (List.map viewShortcutGroup spec.rows)
        , div [ Attr.class "shortcut-help-extra" ] spec.extra
        , div
            [ Attr.style "margin-top" "12px"
            , Attr.style "color" Theme.textMuted
            ]
            [ text spec.footnote ]
        ]


{-| Layout rules that need media queries, which inline styles cannot express.
Desktop keeps the original multi-column layout; narrow screens get tighter
padding, larger text, one column of groups and rows whose description wraps
under the keys.
-}
viewStyles : Html msg
viewStyles =
    Html.node "style"
        []
        [ text """
.shortcut-help { padding: 16px 20px; font-size: 12px; }
.shortcut-help-groups {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
    gap: 8px 24px;
}
.shortcut-help-rows {
    margin: 0;
    display: grid;
    grid-template-columns: 10.5em minmax(0, 1fr);
    column-gap: 12px;
    line-height: 1.8;
}
.shortcut-help-rows dt { margin: 0; font-weight: 400; }
.shortcut-help-rows dd { margin: 0; }
@media (max-width: 480px) {
    .shortcut-help { padding: 12px; font-size: 13px; }
    .shortcut-help-groups { grid-template-columns: minmax(0, 1fr); gap: 12px; }
    .shortcut-help-rows {
        grid-template-columns: minmax(0, 1fr);
        line-height: 1.5;
    }
    .shortcut-help-rows dt { margin-top: 6px; }
    .shortcut-help-rows dd { padding-left: 8px; }
}
"""
        ]


{-| One headed group of the shortcut reference.
-}
viewShortcutGroup : ( String, List ( String, String ) ) -> Html msg
viewShortcutGroup ( heading, rows ) =
    div []
        [ viewGroupHeading heading

        -- A fixed key column, so descriptions line up from group to group
        -- (see `viewStyles`; narrow screens stack keys above descriptions).
        , dl [ Attr.class "shortcut-help-rows" ]
            (List.concatMap viewShortcutRow rows)
        ]


{-| The small uppercase heading shared by shortcut groups and extra sections.
-}
viewGroupHeading : String -> Html msg
viewGroupHeading heading =
    h3
        [ Attr.style "margin" "0 0 4px"
        , Attr.style "font-weight" "400"
        , Attr.style "color" Theme.textMuted
        , Attr.style "text-transform" "uppercase"
        , Attr.style "letter-spacing" "0.06em"
        , Attr.style "font-size" "10px"
        ]
        [ text heading ]


{-| One key/description pair of the shortcut reference.
-}
viewShortcutRow : ( String, String ) -> List (Html msg)
viewShortcutRow ( keys, description ) =
    [ dt [] (viewKeys keys)
    , dd [] [ text description ]
    ]


{-| Render a key combination such as "Ctrl Shift G" or "Enter / Double-click".

Alternatives are separated by " / ". Within an alternative, tokens that look
like keys become key caps and the rest stay as plain words.

-}
viewKeys : String -> List (Html msg)
viewKeys keys =
    String.split " / " keys
        |> List.map viewAlternative
        |> List.intersperse [ text " / " ]
        |> List.concat


{-| One alternative of a key combination, e.g. "Shift + drag".
-}
viewAlternative : String -> List (Html msg)
viewAlternative alternative =
    let
        rawTokens =
            String.split " " alternative
                |> List.filter (\token -> token /= "")

        tagged =
            tagTokens rawTokens
    in
    if List.any (\t -> t.isKey) tagged then
        viewTokens Nothing tagged

    else
        [ text (String.join " " rawTokens) ]


type alias Token =
    { prefix : String
    , core : String
    , suffix : String
    , isKey : Bool
    }


{-| Tag each whitespace-separated token with whether its core (without outer
parentheses or trailing comma) is a key cap. A lone `"+"` is a key cap only
when it represents the zoom key (e.g. `"+ -"` or `"Wheel, + -"`), not when it
joins a chord like `"Shift + drag"`.
-}
tagTokens : List String -> List Token
tagTokens rawTokens =
    let
        go prev rest =
            case rest of
                [] ->
                    []

                raw :: tail ->
                    let
                        ( prefix, core, suffix ) =
                            stripPunctuation raw

                        nextCore =
                            List.head tail
                                |> Maybe.map (stripPunctuation >> (\( _, c, _ ) -> c))

                        isKey =
                            if core == "+" then
                                nextCore == Just "-" || prev == Just "+"

                            else
                                isKeyToken core
                    in
                    { prefix = prefix, core = core, suffix = suffix, isKey = isKey }
                        :: go (Just core) tail
    in
    go Nothing rawTokens


stripPunctuation : String -> ( String, String, String )
stripPunctuation raw =
    let
        ( prefix, withoutLead ) =
            if String.startsWith "(" raw && String.length raw > 1 then
                ( "(", String.dropLeft 1 raw )

            else
                ( "", raw )

        ( core, suffix ) =
            if String.endsWith ")" withoutLead && String.length withoutLead > 1 then
                ( String.dropRight 1 withoutLead, ")" )

            else if String.endsWith "," withoutLead && String.length withoutLead > 1 then
                ( String.dropRight 1 withoutLead, "," )

            else
                ( withoutLead, "" )
    in
    ( prefix, core, suffix )


{-| Render tokens in order. Two adjacent key caps get a thin space between them,
and every other neighbour gets an ordinary space.
-}
viewTokens : Maybe Bool -> List Token -> List (Html msg)
viewTokens previous tokens =
    case tokens of
        [] ->
            []

        tok :: rest ->
            let
                separator =
                    case previous of
                        Nothing ->
                            []

                        Just True ->
                            if tok.isKey && tok.prefix == "" then
                                [ text "\u{2009}" ]

                            else
                                [ text " " ]

                        Just False ->
                            [ text " " ]

                piece =
                    if tok.isKey then
                        (if tok.prefix == "" then
                            []

                         else
                            [ text tok.prefix ]
                        )
                            ++ [ kbd keyCapStyles [ text tok.core ] ]
                            ++ (if tok.suffix == "" then
                                    []

                                else
                                    [ text tok.suffix ]
                               )

                    else
                        [ text (tok.prefix ++ tok.core ++ tok.suffix) ]
            in
            separator ++ piece ++ viewTokens (Just (tok.isKey && tok.suffix == "")) rest


{-| Whether a token is a key cap rather than a word. Key names are listed
explicitly. Other short tokens count as keys only when they contain no lowercase
letters, so "W", "[" and "5" are keys while "Drag", "Click" and "a" are words.
Separator punctuation and a lone "+" (handled in `tagTokens`) stay plain text.
-}
isKeyToken : String -> Bool
isKeyToken token =
    if List.member token plainPunctuation then
        False

    else
        List.member token namedKeys
            || (String.length token <= 6 && not (String.any Char.isLower token))


plainPunctuation : List String
plainPunctuation =
    [ "+", "·", "–", "—", "…", "½" ]


{-| Key names that are longer than the short-token rule allows, or that would
otherwise be mistaken for plain words.
-}
namedKeys : List String
namedKeys =
    [ "Esc", "Enter", "Shift", "Ctrl", "Alt", "Space", "Delete", "Arrows", "Home", "PageUp", "PageDown", "PgUp", "PgDn", "Tab", "Backspace" ]


{-| Styling for a key cap.
-}
keyCapStyles : List (Html.Attribute msg)
keyCapStyles =
    [ Attr.style "padding" "1px 6px"
    , Attr.style "border" ("1px solid " ++ Theme.borderDefault)
    , Attr.style "border-bottom-width" "2px"
    , Attr.style "border-radius" "4px"
    , Attr.style "background" Theme.panelSubtleBackground
    , Attr.style "font-family" "monospace"
    , Attr.style "font-size" "11px"
    , Attr.style "white-space" "nowrap"
    ]
