module Game.HudScale exposing
    ( scopeClass, toastTextClass, noticeTextClass, iconClass
    , icon
    )

{-| Notification sizes that follow the game view, not the window: a toast,
a notice or the connection banner is as big on a 1080p screen as it looks
on a phone, and each half of a split screen sizes its own.

The classes are the `@utility` rules of `brick-frame-ui/game.css` (so a game
using `elm-tailwind-classes` also has them as `Tw.hud_scope`,
`Tw.hud_toast_text`, `Tw.hud_notice_text` and `Tw.hud_icon`):

  - `hud-scope` on the HUD root (an `absolute inset-0` box) makes it the size
    container the others measure (`container-type: size`). Outside a scope they
    measure the small viewport instead.
  - `hud-toast-text`: toast titles, 18 px on a phone in landscape up to 36 px.
  - `hud-notice-text`: notices and banners, 12 px up to 18 px.
  - `hud-icon`: an icon `1.25em` square, beside text of either size.

Size the rest of a notice in `em` (`px-[0.9em] py-[0.3em] gap-[0.4em]`) so it
grows with its text.

@docs scopeClass, toastTextClass, noticeTextClass, iconClass
@docs icon

-}

import FeatherIcons
import Html exposing (Html)
import Html.Attributes as Attr
import Svg.Attributes as SA


{-| `hud-scope`: the HUD root, the size container the other classes measure.
-}
scopeClass : String
scopeClass =
    "hud-scope"


{-| `hud-toast-text`: the font size of a toast's main line.
-}
toastTextClass : String
toastTextClass =
    "hud-toast-text"


{-| `hud-notice-text`: the font size of a notice, a subtitle or a banner.
-}
noticeTextClass : String
noticeTextClass =
    "hud-notice-text"


{-| `hud-icon`: an icon sized to its text (`1.25em`).
-}
iconClass : String
iconClass =
    "hud-icon"


{-| A Feather icon sized to the text beside it (`hud-icon`), in the given
colour classes (e.g. `"text-brand-yellow"`). It is 20 px where the game's CSS
lacks the `hud-icon` utility. Hidden from screen readers.
-}
icon : String -> FeatherIcons.Icon -> Html msg
icon colour feather =
    feather
        |> FeatherIcons.withSize 20
        |> FeatherIcons.toHtml
            [ SA.class (String.trim (iconClass ++ " " ++ colour))
            , Attr.attribute "aria-hidden" "true"
            ]
