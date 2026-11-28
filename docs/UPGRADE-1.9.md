# Just Type It 1.9 — twenty useful additions

Brand: user-supplied notebook + glowing keyboard artwork, not a generated substitute. The original JPEG is retained in `assets/brand/logo-source.jpeg`; derived Mac and Windows icon files are reproducible.

| # | New capability | Check |
|---|---|---|
| 1 | Sentence case for a selection | Sentence/punctuation case fixture |
| 2 | Title case | Mixed-case title fixture |
| 3 | Uppercase | Accents preserved |
| 4 | Lowercase | Accents preserved |
| 5 | Tidy horizontal spacing | Preserve paragraphs |
| 6 | Compact blank lines | Preserve one paragraph break |
| 7 | Sort lines | Deterministic case-insensitive order |
| 8 | Remove duplicate lines | Stable first occurrence |
| 9 | Turn lines into bullets | Replace existing markers safely |
| 10 | Turn lines into a numbered list | Sequential numbering, no double markers |
| 11 | AI welcome message | No invented offers/promises |
| 12 | AI thank-you message | Grounded in supplied context |
| 13 | AI customer-support reply | No invented refund or policy |
| 14 | AI explain a change | Plain-language explanation |
| 15 | AI social post | No invented claims or hashtags |
| 16 | AI English + Spanish message | Explicit bilingual output, not conflicting language rules |
| 17 | Document word target | Bounded progress, persisted target |
| 18 | Focus writing view | Restore all editor panels |
| 19 | Adjustable editor text size | Validated range, persisted size |
| 20 | Export suggestion report | Plain Markdown, no automatic upload |

## Verified locally

- Mac `--self-test --release-19`: twenty feature checks plus Spanish sentence case, selection-only editing, native undo, preference boundaries, bilingual protected details, logo loading and primary-text contrast: passed.
- Native Mac focus toggle: editor instance and text preserved when entering/exiting. A visible exit control is verified. Native editor text-size change is verified without changing writing.
- Real Apple Intelligence: all six new actions returned checked sample output. Welcome and thanks initially dropped supplied names; the instructions were tightened and rerun successfully. Those tests check required content and formatting, not arbitrary semantic accuracy.
- Windows: **137 cross-platform engine tests pass**. Includes ten offline transforms, six new model instruction/transport paths through a fake local Ollama server, bilingual numeric/ID protection and report generation. Windows app builds without warnings. Fake server results are not real Windows-model linguistic evaluation.
- English: original corpus **64/64**, harder corpus **46/46**. Spanish: **38/38**. Correct-writing corpora passed without correctness flags. Outlook compatibility fixtures **5/5**. Shared rule export is unchanged and synchronized.
- Mac native search/correction control checks passed. Main workspace reviewed in light/dark, focus screen, generated rewrite preview and creator story rendered. Primary text on the four brand surfaces measured at least **18.8:1 light / 15.2:1 dark** on this Mac; this is not a full accessibility certification.
- Live Word, Chrome textarea/rich-text, and an AI-only Chrome correction passed end to end. TextEdit typing initially failed; the harness was tightened to check the actual focused text area (not merely the active app), then the seven checks passed. No broad claim of all-app compatibility follows.
- Warmed grammar benchmark: about **1 ms email, 4 ms page, 14 ms 2,800-word document, 19 ms after appending text** in a measured run. These are engine timings, not guaranteed visible-suggestion latency.
- Production PNG alpha/size and ICO size entries validated. Mac icons derive from the same supplied image; no substitute logo generated.
- GitHub Actions is working again for this release. Mac build/regressions passed. Windows engine tests, native editor runtime checks, Notepad accessibility/correction, clipboard restoration and packaging passed after fixing a real undo issue: review highlighting is now applied with RichEdit undo recording suspended, preserving the user's text-edit undo history. No failed CI run is counted as a pass.

## Style and assets

The interface follows the actual artwork: navy canvas, blue-slate cards, violet/cyan accents, a restrained pink/amber divider, rounded key-like action buttons, and warm paper in light appearance. The body text remains calm/high-contrast. Native title bars and dialogs remain controlled by the platform. The monochrome menu-bar glyph is intentionally retained for small-size legibility.

Screenshots in `docs/screenshots` are real native-rendered screens with isolated synthetic documents. No user document list, private messages or personal clipboard contents are published. Reproduce with `zsh scripts/capture-screenshots.sh`; the script stops on a failed capture/check. Individual capture runs were repeated after transient window/focus failures; no failed image is presented as a feature demonstration.

## Limits

- AI actions need ready Apple Intelligence on Mac or an installed compatible local Ollama model on Windows. Models can change names/meaning, omit facts or invent wording despite prompt constraints. Review results before using them.
- Ten offline transforms intentionally modify the selected text (or whole document if no selection), including proper-noun case. Line tools can reorder/remove lines; use undo if not intended.
- Word target is an editor-wide saved preference, not a separate goal for each document. Reports contain the visible suggestions and are only written where you choose.
- Bilingual output must use the two labels and preserve protected tokens separately in both sections; conservative matching can reject legitimate formatting changes.
- Windows native runtime tests passed on the GitHub Windows runner; no physical Windows display or exhaustive DPI/theme visual matrix was reviewed. Real local-AI generation was checked on Mac; Windows model transport was checked with a fake local server.
- No market-wide superiority or perfect grammar/AI claim is made. Google Docs and other custom canvas editors still require exposed accessibility text, and some fields are unsupported.
