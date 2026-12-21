# A little brighter — Just Type It

## The source of truth

`assets/brand/logo-source.jpeg` is the original notebook and keyboard artwork. `assets/brand/notebook-keyboard-transparent.png` isolates those objects on a transparent canvas. `scripts/prepare-brand.py` exports the production `app-icon.png` and Windows ICO from this cutout; `build-app.sh` generates the Mac ICNS from the same artwork.

To export the PNG and Windows icon from the transparent master, use `python3 scripts/prepare-brand.py` (requires Pillow). The app build itself uses the committed production PNG and native Swift icon resizing.

## Voice

Helpful, warm, lightly playful. “Your voice. A little brighter.” Prefer clear instructions over feature jargon. Never imply flawless grammar, guaranteed privacy outside the documented local routes, verified attachments, or perfect AI output.

## Visual language

- The writing workspace uses the requested Grammarly-style visual treatment: neutral page, green primary action, generous writing space and a separate suggestion column. The Just Type It name and notebook artwork remain its identifiers.
- Use native system type and short text labels. Category colors distinguish types of suggestions; each card also names its category. Keep notebook colors in the artwork rather than filling the writing surface with them.
- Native dialogs and window chrome stay system-controlled. The original navy workspace in the 1.9 screenshot tour is historical.
- Primary-label contrast was checked against the four main adaptive surfaces. Preserve contrast when editing colors; disabled/decorative controls use different roles and need their own review.
- Full-color illustration for the app icon, sidebar, review header and About/story. Keep the monochrome menu-bar glyph readable at small sizes.
- No looping glow/animation in the writing surface. The artwork can be lively without making the editor busy.

## Screenshots

In Settings → Appearance, **Light** and **Dark** keep the green workspace. **System** follows the OS. **SR Mode Light** and **SR Mode Dark** are Stefano's Personal alternatives:

| Theme | Canvas | Cards | Text | Primary / small red text | Secondary |
|---|---|---|---|---|---|
| SR Mode Light | `#eef6f9` | `#ffffff` | `#0a2230` | `#e60012` / `#b8000f` | `#1447e6` blue |
| SR Mode Dark | `#000000` | `#0a0b10` | `#f2f5ff` | `#ff1a1a` / `#ff5c5c` | `#fff200` yellow |

Screenshots in `docs/screenshots` are real rendered native screens using synthetic writing. Never publish a user's document list, messages, clipboard contents, account data, or personal desktop. Label actual model output as such and keep screenshot fixtures separate from saved user writing.
