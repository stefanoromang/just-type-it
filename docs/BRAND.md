# A little brighter — Just Type It

## The source of truth

`assets/brand/logo-source.jpeg` is the supplied notebook + keyboard artwork. It is not replaced with a generated lookalike. `app-icon.png` is the production square crop with transparent rounded corners; `windows/JustTypeIt/AppIcon.ico` contains Windows icon sizes. Mac ICNS is generated during `build-app.sh`.

To rebuild the crop/Windows icon, use `python3 scripts/prepare-brand.py` (requires Pillow, already present on the development machine). The app build itself does not require Pillow: it uses the committed production PNG and native Swift icon resizing. A different-aspect source deliberately fails the crop check and needs review.

## Voice

Helpful, warm, lightly playful. “Your voice. A little brighter.” Prefer clear instructions over feature jargon. Never imply flawless grammar, guaranteed privacy outside the documented local routes, verified attachments, or perfect AI output.

## Visual language

- Violet (`#7859DE`, approximately) and cyan (`#24A6D6`) are accent colors from the supplied artwork. Keep small accents; the editor stays quiet and readable.
- Native system typography; dark navy canvas, blue-slate cards and warm paper in light mode. Adaptive violet is lighter on dark surfaces. Cyan, pink and amber appear in quiet dividers rather than behind body copy.
- Native Mac window chrome stays system-managed. The Windows main editor/rewrite use the same navy palette; its native dialogs remain system-controlled.
- Primary-label contrast was checked against the four main adaptive surfaces. Preserve contrast when editing colors; disabled/decorative controls use different roles and need their own review.
- Full-color illustration for the app icon, sidebar, review header and About/story. Keep the monochrome menu-bar glyph readable at small sizes.
- No looping glow/animation in the writing surface. The artwork can be lively without making the editor busy.

## Screenshots

Screenshots in `docs/screenshots` are real rendered native screens using synthetic writing. Never publish a user's document list, messages, clipboard contents, account data, or personal desktop. Label actual model output as such and keep screenshot fixtures separate from saved user writing.
