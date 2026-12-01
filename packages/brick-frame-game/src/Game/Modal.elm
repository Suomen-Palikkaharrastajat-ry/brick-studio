module Game.Modal exposing
    ( ModalConfig
    , ShareDialogConfig
    , modalFrame
    , modalKeyDecoder
    , shareDialog
    , shareQrView
    )

{-| Shared modal frame, Escape key decoder, and builder share dialog (link
field, copy button, `.io` download, and responsive QR code). Uses inline styles
rather than Tailwind classes so shared package builds stay independent of
application Tailwind configs.
-}

import FeatherIcons
import Game.QrShare as QrShare exposing (QrCode(..))
import Html exposing (Html, button, div, h3, span, text, textarea)
import Html.Attributes as Attr
import Html.Events exposing (onClick)
import Json.Decode as Decode
import QRCode
import Svg.Attributes


{-| Configuration for `modalFrame`.
-}
type alias ModalConfig msg =
    { id : String
    , testId : String
    , title : String
    , closeLabel : String
    , onClose : msg
    }


{-| Configuration for `shareDialog`.
-}
type alias ShareDialogConfig msg =
    { id : String
    , title : String
    , closeLabel : String
    , onClose : msg
    , codeLabel : String
    , copyLabel : String
    , copyButtonLabel : String
    , copiedLabel : String
    , copied : Bool
    , onCopy : msg
    , downloadIoLabel : String
    , onDownloadIo : msg
    , link : String
    , qr : QrCode
    , qrCaption : String
    , qrTooLarge : Int -> Int -> String
    , width : Int
    , height : Int
    }


legoWhite : String
legoWhite =
    "#ffffff"


legoYellow : String
legoYellow =
    "#fac80a"


px : Int -> String
px n =
    String.fromInt n ++ "px"


secondaryButtonStyle : List (Html.Attribute msg)
secondaryButtonStyle =
    [ Attr.type_ "button"
    , Attr.style "padding" "10px 14px"
    , Attr.style "min-height" "44px"
    , Attr.style "max-width" "100%"
    , Attr.style "border-radius" "8px"
    , Attr.style "background" "rgba(15, 23, 42, 0.8)"
    , Attr.style "color" legoWhite
    , Attr.style "font-weight" "700"
    , Attr.style "font-size" "12px"
    , Attr.style "cursor" "pointer"
    , Attr.style "border" "1px solid rgba(148, 163, 184, 0.3)"
    , Attr.style "touch-action" "manipulation"
    ]


sectionLabel : String -> Html msg
sectionLabel label =
    div
        [ Attr.style "font-size" "11px"
        , Attr.style "font-weight" "800"
        , Attr.style "color" "#94a3b8"
        , Attr.style "text-transform" "uppercase"
        , Attr.style "letter-spacing" "0.5px"
        ]
        [ text label ]


{-| Modal backdrop + dialog frame with a 44 px close button and `tabindex="-1"`
for programmatic focus.
-}
modalFrame : ModalConfig msg -> List (Html msg) -> Html msg
modalFrame config body =
    div
        [ Attr.attribute "data-testid" "modal-layer"
        , Attr.style "position" "fixed"
        , Attr.style "inset" "0"
        , Attr.style "z-index" "60"
        , Attr.style "display" "flex"
        , Attr.style "align-items" "center"
        , Attr.style "justify-content" "center"
        , Attr.style "box-sizing" "border-box"
        , Attr.style "padding" "max(12px, env(safe-area-inset-top)) max(12px, env(safe-area-inset-right)) max(12px, env(safe-area-inset-bottom)) max(12px, env(safe-area-inset-left))"
        ]
        [ div
            [ Attr.attribute "data-testid" "modal-backdrop"
            , Attr.attribute "aria-hidden" "true"
            , onClick config.onClose
            , Attr.style "position" "absolute"
            , Attr.style "inset" "0"
            , Attr.style "background" "rgba(2, 6, 23, 0.66)"
            , Attr.style "backdrop-filter" "blur(2px)"
            , Attr.style "-webkit-backdrop-filter" "blur(2px)"
            , Attr.style "touch-action" "none"
            ]
            []
        , div
            [ Attr.id config.id
            , Attr.attribute "data-testid" config.testId
            , Attr.attribute "role" "dialog"
            , Attr.attribute "aria-modal" "true"
            , Attr.attribute "aria-label" config.title
            , Attr.tabindex -1
            , Attr.style "position" "relative"
            , Attr.style "width" "100%"
            , Attr.style "max-width" "680px"
            , Attr.style "max-height" "100%"
            , Attr.style "overflow-y" "auto"
            , Attr.style "box-sizing" "border-box"
            , Attr.style "padding" "12px 16px 16px"
            , Attr.style "border-radius" "16px"
            , Attr.style "background" "rgba(5, 19, 29, 0.98)"
            , Attr.style "border" "1px solid rgba(255, 255, 255, 0.15)"
            , Attr.style "box-shadow" "0 20px 48px rgba(0, 0, 0, 0.55)"
            , Attr.style "color" "#f8fafc"
            , Attr.style "outline" "none"
            ]
            [ div
                [ Attr.style "display" "flex"
                , Attr.style "align-items" "center"
                , Attr.style "justify-content" "space-between"
                , Attr.style "gap" "8px"
                , Attr.style "margin-bottom" "12px"
                ]
                [ h3
                    [ Attr.style "font-size" "14px"
                    , Attr.style "font-weight" "800"
                    , Attr.style "color" legoYellow
                    , Attr.style "text-transform" "uppercase"
                    , Attr.style "margin" "0"
                    ]
                    [ text config.title ]
                , button
                    [ Attr.type_ "button"
                    , onClick config.onClose
                    , Attr.attribute "data-testid" "modal-close"
                    , Attr.attribute "aria-label" config.closeLabel
                    , Attr.title config.closeLabel
                    , Attr.style "width" "44px"
                    , Attr.style "height" "44px"
                    , Attr.style "flex-shrink" "0"
                    , Attr.style "border-radius" "50%"
                    , Attr.style "border" "1px solid rgba(148, 163, 184, 0.4)"
                    , Attr.style "background" "rgba(15, 23, 42, 0.85)"
                    , Attr.style "color" legoWhite
                    , Attr.style "cursor" "pointer"
                    , Attr.style "display" "flex"
                    , Attr.style "align-items" "center"
                    , Attr.style "justify-content" "center"
                    , Attr.style "touch-action" "manipulation"
                    ]
                    [ FeatherIcons.x |> FeatherIcons.withSize 18 |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ] ]
                ]
            , div [] body
            ]
        ]


{-| Decode `Escape` / `Esc` key presses to `closeMsg`.
-}
modalKeyDecoder : msg -> Decode.Decoder msg
modalKeyDecoder closeMsg =
    Decode.field "key" Decode.string
        |> Decode.andThen
            (\key ->
                if key == "Escape" || key == "Esc" then
                    Decode.succeed closeMsg

                else
                    Decode.fail "not Escape"
            )


{-| Complete builder share dialog (link textarea, copy buttons, `.io` download,
and QR code).
-}
shareDialog : ShareDialogConfig msg -> Html msg
shareDialog cfg =
    modalFrame
        { id = cfg.id
        , testId = "share-dialog"
        , title = cfg.title
        , closeLabel = cfg.closeLabel
        , onClose = cfg.onClose
        }
        [ div
            [ Attr.style "display" "flex"
            , Attr.style "flex-wrap" "wrap"
            , Attr.style "gap" "16px"
            , Attr.style "align-items" "flex-start"
            , Attr.style "justify-content" "center"
            ]
            [ div
                [ Attr.style "display" "flex"
                , Attr.style "flex-direction" "column"
                , Attr.style "gap" "8px"
                , Attr.style "flex" "1 1 240px"
                , Attr.style "min-width" "0"
                ]
                [ sectionLabel cfg.codeLabel
                , div [ Attr.style "display" "flex", Attr.style "gap" "6px", Attr.style "align-items" "stretch" ]
                    [ textarea
                        [ Attr.attribute "data-testid" "share-code"
                        , Attr.readonly True
                        , Attr.rows 3
                        , Attr.value cfg.link
                        , Attr.attribute "aria-label" cfg.codeLabel
                        , Attr.attribute "spellcheck" "false"
                        , Attr.style "flex" "1"
                        , Attr.style "min-width" "0"
                        , Attr.style "box-sizing" "border-box"
                        , Attr.style "padding" "8px"
                        , Attr.style "border-radius" "8px"
                        , Attr.style "background" "rgba(15, 23, 42, 0.8)"
                        , Attr.style "border" "1px solid rgba(148, 163, 184, 0.3)"
                        , Attr.style "color" legoWhite
                        , Attr.style "font-family" "monospace"
                        , Attr.style "font-size" "16px"
                        , Attr.style "line-height" "1.4"
                        , Attr.style "word-break" "break-all"
                        , Attr.style "resize" "none"
                        , Attr.style "user-select" "text"
                        , Attr.style "-webkit-user-select" "text"
                        ]
                        []
                    , button
                        [ Attr.type_ "button"
                        , onClick cfg.onCopy
                        , Attr.attribute "data-testid" "share-copy-icon"
                        , Attr.attribute "aria-label" cfg.copyLabel
                        , Attr.title cfg.copyLabel
                        , Attr.style "width" "44px"
                        , Attr.style "min-height" "44px"
                        , Attr.style "flex-shrink" "0"
                        , Attr.style "display" "flex"
                        , Attr.style "align-items" "center"
                        , Attr.style "justify-content" "center"
                        , Attr.style "border-radius" "8px"
                        , Attr.style "background" "rgba(15, 23, 42, 0.8)"
                        , Attr.style "color" legoWhite
                        , Attr.style "cursor" "pointer"
                        , Attr.style "border" "1px solid rgba(148, 163, 184, 0.3)"
                        , Attr.style "touch-action" "manipulation"
                        ]
                        [ FeatherIcons.copy |> FeatherIcons.withSize 18 |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ] ]
                    ]
                , div [ Attr.style "display" "flex", Attr.style "flex-wrap" "wrap", Attr.style "align-items" "center", Attr.style "gap" "8px" ]
                    [ button
                        (Attr.attribute "data-testid" "share-copy" :: onClick cfg.onCopy :: secondaryButtonStyle)
                        [ text cfg.copyButtonLabel ]
                    , if cfg.copied then
                        span
                            [ Attr.attribute "data-testid" "share-copied"
                            , Attr.attribute "role" "status"
                            , Attr.style "font-size" "12px"
                            , Attr.style "color" "#86efac"
                            ]
                            [ text cfg.copiedLabel ]

                      else
                        text ""
                    ]
                , button
                    (Attr.attribute "data-testid" "share-download-io"
                        :: onClick cfg.onDownloadIo
                        :: Attr.style "display" "inline-flex"
                        :: Attr.style "align-items" "center"
                        :: Attr.style "gap" "6px"
                        :: Attr.style "align-self" "flex-start"
                        :: secondaryButtonStyle
                    )
                    [ FeatherIcons.download |> FeatherIcons.withSize 16 |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ]
                    , span [] [ text cfg.downloadIoLabel ]
                    ]
                ]
            , shareQrView
                { qr = cfg.qr
                , caption = cfg.qrCaption
                , tooLarge = cfg.qrTooLarge
                , width = cfg.width
                , height = cfg.height
                }
            ]
        ]


{-| Responsive QR SVG box (or size-exceeded status notice).
-}
shareQrView : { qr : QrCode, caption : String, tooLarge : Int -> Int -> String, width : Int, height : Int } -> Html msg
shareQrView cfg =
    case cfg.qr of
        QrReady qr ->
            let
                size : Int
                size =
                    clamp 120 320 (min (cfg.width - 72) (cfg.height - 140))
            in
            div
                [ Attr.attribute "data-testid" "share-qr"
                , Attr.style "display" "flex"
                , Attr.style "flex-direction" "column"
                , Attr.style "align-items" "center"
                , Attr.style "gap" "6px"
                , Attr.style "max-width" "100%"
                ]
                [ div
                    [ Attr.attribute "data-testid" "share-qr-code"
                    , Attr.style "width" (px size)
                    , Attr.style "max-width" "100%"
                    , Attr.style "aspect-ratio" "1 / 1"
                    , Attr.style "box-sizing" "border-box"
                    , Attr.style "padding" "6px"
                    , Attr.style "border-radius" "8px"
                    , Attr.style "background" "#ffffff"
                    ]
                    [ QRCode.toSvg [ Svg.Attributes.width "100%", Svg.Attributes.height "100%" ] qr ]
                , div
                    [ Attr.attribute "data-testid" "share-qr-caption"
                    , Attr.style "font-size" "12px"
                    , Attr.style "color" "#cbd5e1"
                    , Attr.style "text-align" "center"
                    ]
                    [ text cfg.caption ]
                ]

        TooLong length ->
            div
                [ Attr.attribute "data-testid" "share-qr-too-large"
                , Attr.attribute "role" "status"
                , Attr.style "font-size" "12px"
                , Attr.style "color" "#fbbf24"
                ]
                [ text (cfg.tooLarge length QrShare.maxQrLength) ]
