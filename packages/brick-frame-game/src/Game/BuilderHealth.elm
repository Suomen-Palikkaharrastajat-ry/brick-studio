module Game.BuilderHealth exposing
    ( computeFixes
    , viewTidyButton
    )

{-| Shared build-health helper wrapping `Studio.Health` for the Brick Frame
game builders.

`computeFixes` inspects the current document and part cache while treating all
glued placements (and submodel constituents, via `Document.gluedPlacementIds`)
as immovable supports/obstacles. `viewTidyButton` renders a `44×44px`
touch-friendly button using inline styles that highlights yellow when fixes are
available and sits muted/disabled when the build is clean.

@docs computeFixes
@docs viewTidyButton

-}

import FeatherIcons
import Html exposing (Html, button, span, text)
import Html.Attributes as Attr
import Html.Events exposing (onClick)
import LDraw.Document as Document
import LDraw.Resolve exposing (PartCache)
import Set exposing (Set)
import Studio.Core as Core
import Studio.Health as Health


{-| Compute the ordered `Studio.Health` fixes for the current document while
keeping all glued placements fixed in place.
-}
computeFixes : Core.Model -> List Health.Fix
computeFixes studio =
    let
        doc : Document.Document
        doc =
            Core.getDocument studio

        cache : PartCache
        cache =
            studio.viewport.partCache

        glued : Set Int
        glued =
            Document.gluedPlacementIds doc
    in
    Health.plan cache doc glued (Health.check cache doc glued)


{-| Render the `44×44px` touch-friendly Tidy Up button.

When `count > 0`, the button is enabled and highlighted yellow so players can
apply the pending `Studio.Health` fixes. When `count <= 0`, it is muted and
disabled with `cleanLabel`.

-}
viewTidyButton :
    { count : Int
    , label : String
    , cleanLabel : String
    , compact : Bool
    , onClick : msg
    , testId : Maybe String
    }
    -> Html msg
viewTidyButton cfg =
    let
        hasFixes : Bool
        hasFixes =
            cfg.count > 0

        accessibleLabel : String
        accessibleLabel =
            if hasFixes then
                cfg.label ++ " (" ++ String.fromInt cfg.count ++ ")"

            else
                cfg.cleanLabel

        icon : Html msg
        icon =
            (if hasFixes then
                FeatherIcons.crosshair

             else
                FeatherIcons.checkCircle
            )
                |> FeatherIcons.withSize 18
                |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ]

        clickAttrs : List (Html.Attribute msg)
        clickAttrs =
            if hasFixes then
                [ onClick cfg.onClick ]

            else
                []

        testIdAttrs : List (Html.Attribute msg)
        testIdAttrs =
            case cfg.testId of
                Just tid ->
                    [ Attr.attribute "data-testid" tid ]

                Nothing ->
                    []

        contents : List (Html msg)
        contents =
            if cfg.compact then
                if hasFixes then
                    [ icon
                    , span
                        [ Attr.style "font-size" "11px"
                        , Attr.style "font-weight" "800"
                        , Attr.style "line-height" "1"
                        , Attr.style "font-variant-numeric" "tabular-nums"
                        ]
                        [ text (String.fromInt cfg.count) ]
                    ]

                else
                    [ icon ]

            else
                [ icon
                , span
                    [ Attr.style "font-size" "12px"
                    , Attr.style "font-weight" "800"
                    , Attr.style "white-space" "nowrap"
                    ]
                    [ text accessibleLabel ]
                ]
    in
    button
        ([ Attr.type_ "button"
         , Attr.disabled (not hasFixes)
         , Attr.title accessibleLabel
         , Attr.attribute "aria-label" accessibleLabel
         , Attr.style "display" "inline-flex"
         , Attr.style "align-items" "center"
         , Attr.style "justify-content" "center"
         , Attr.style "gap" "6px"
         , Attr.style "min-width" "44px"
         , Attr.style "height" "44px"
         , Attr.style "padding"
            (if cfg.compact then
                "0 8px"

             else
                "0 12px"
            )
         , Attr.style "flex-shrink" "0"
         , Attr.style "border-radius" "10px"
         , Attr.style "box-sizing" "border-box"
         , Attr.style "touch-action" "manipulation"
         , Attr.style "transition" "all 0.15s ease"
         , Attr.style "border"
            (if hasFixes then
                "1px solid #fac80a"

             else
                "1px solid rgba(255, 255, 255, 0.15)"
            )
         , Attr.style "background"
            (if hasFixes then
                "#fac80a"

             else
                "rgba(15, 23, 42, 0.8)"
            )
         , Attr.style "color"
            (if hasFixes then
                "#05131d"

             else
                "#94a3b8"
            )
         , Attr.style "opacity"
            (if hasFixes then
                "1"

             else
                "0.6"
            )
         , Attr.style "cursor"
            (if hasFixes then
                "pointer"

             else
                "default"
            )
         ]
            ++ testIdAttrs
            ++ clickAttrs
        )
        contents
