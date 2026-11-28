<p align="center">
  <img src="assets/brand/app-icon.png" width="150" alt="Just Type It — notebook and glowing keyboard">
</p>

<h1 align="center">Big ideas. Fewer typos.</h1>

<p align="center">
  <b>Just Type It</b> · Your voice. A little brighter.<br>
  A free, local-first writing assistant for Mac and Windows.<br><br>
  Created by <b>Stefano Roman Gunness</b> · MIT licensed · No account required
</p>

<p align="center">
  <a href="https://github.com/stefanoromang/just-type-it/releases/latest">Get the app</a> ·
  <a href="#a-little-tour">See it in action</a> ·
  <a href="#20-new-ways-to-get-unstuck">What's new</a> ·
  <a href="#why-stefano-built-it-in-three-little-steps">Why it exists</a>
</p>

---

## Write the message. Not a wrestling match.

The email is almost right. The idea is there. One sentence is doing cartwheels.

**Just type it.** The app checks supported text fields as you write. Click an underline, review the suggestion, and decide what stays. Highlight a passage to make it more professional, more casual, shorter—or Spanish. Your words don't need to leave the party to get a little polish.

- **Catch the little things.** Spelling, grammar, punctuation, and commonly confused words.
- **Keep the big things yours.** Reviewable suggestions, editable previews, and tested correction undo.
- **Bring the right energy.** Seven customizable Quick Actions, with more writing styles a click away.
- **Work in two languages.** English and Spanish are on by default. Choose from 27 writing-language entries; support depth depends on system dictionaries and the available local model.
- **Keep it local.** Apple Intelligence on Mac; optional local Ollama on Windows. No cloud AI account added by this app.

> **A sensible promise:** helpful checks, not infallibility. Supported apps must expose editable text and word positions. AI can make mistakes; review important writing.

## A little tour

These are screenshots of the native Mac interface with **synthetic demo text**, not mockups or screenshots of private documents. The rewrite screen includes actual local-AI output.

### Your writing, with a friendly second pair of eyes
![Just Type It writing workspace, branded sidebar and review panel](docs/screenshots/workspace-dark.png)

### Same clarity, sunny-side up
![Light appearance of the native Just Type It workspace](docs/screenshots/workspace-light.png)

### Pick the tone. Keep the final say.
![Rewrite actions and an editable generated preview](docs/screenshots/rewrite-preview.png)

### Less noise. More words.
![Focus writing view](docs/screenshots/focus-writing.png)

## Why Stefano built it—in three little steps

### 1. Let the ideas out. 💡
A good thought shouldn't get stuck behind a comma. The mission: **write first, polish second**, and stop letting a slightly wobbly sentence interrupt a perfectly good idea.

### 2. Keep your voice. And your privacy. 🔐
A professional email should still sound like **you**, not a committee of office printers. Local writing tools, reviewable changes, and a choice of tones put the author—not the assistant—in charge.

### 3. Bring the help to the words. ✨
Emails. Documents. Everyday messages. Less copy-paste gymnastics; more **“yes, that's what I meant.”** That's the direction behind an assistant that works in supported fields where you're already typing.

*This is the product mission based on the creator's stated goals—not an invented personal biography.*

## 20 new ways to get unstuck

Version **1.9** brings your supplied notebook-and-keyboard artwork into the app, a violet/cyan visual refresh, and these twenty additions:

| Offline tools—no AI needed | New AI writing helpers | Editor comforts |
|---|---|---|
| **1.** Sentence case | **11.** Welcome message | **17.** Word target with progress |
| **2.** Title Case | **12.** Thank-you message | **18.** Focus writing view |
| **3.** UPPERCASE | **13.** Customer-support reply | **19.** Adjustable text size |
| **4.** lowercase | **14.** Explain a correction | **20.** Export suggestion report |
| **5.** Tidy spaces | **15.** Social post | |
| **6.** Compact blank lines | **16.** English + Spanish message | |
| **7.** Sort lines A–Z | | |
| **8.** Remove duplicate lines | | |
| **9.** Lines to bullets | | |
| **10.** Lines to numbered list | | |

**Where to find them:**
- **Writing tools** in the editor toolbar: apply a text tool to the selection, or the whole document if nothing is selected. Case conversion is deliberate—not proofreading—and can change acronyms and names. Undo is available.
- **More styles…** in Rewrite: the six new AI actions join the existing tones, summaries, and translations. Any can be assigned to your seven Quick Actions.
- **Word target / Text size / Export suggestion report** live in Writing tools. Reports are files you choose to save; nothing is automatically uploaded.
- **Focus writing:** hides the review panels. Exit with the visible control; on Mac you can also use **⌘⌥F**.

The customer-support action is instructed not to invent refunds or company policies. That is a prompt constraint, **not a guarantee**. Bilingual detail protection checks both language sections independently.

[Read the twenty-feature test report →](docs/UPGRADE-1.9.md)

## From “hmm” to “send”

**1 — Type normally.** Keep Just Type It running. In supported apps, quick checks appear after a brief pause; deeper local-AI suggestions arrive later.

**2 — Click an underline.** See what changed and why. Accept, dismiss, or add a name to your dictionary. The badge opens the suggestion list.

**3 — Give a passage a new outfit.** Select it and open Rewrite. Choose professional, enthusiastic, casual, shorter, grammar-only, English, Spanish—or another action. Edit the preview, then copy or replace it.

| Action | Mac | Windows |
|---|---|---|
| Check selected text | **⌃⌥G** | **Ctrl+Alt+G** |
| Rewrite selected text | **⌃⌥R** or selection button | **Ctrl+Alt+R** |
| Next / previous editor suggestion | **⌘⌥]** / **⌘⌥[** | **Ctrl+Alt+Down** / **Ctrl+Alt+Up** |
| Focus writing | **⌘⌥F** or Writing tools | Writing tools |

## Get it running

### Mac

Needs **macOS 26 or later**. Apple Intelligence features need an eligible Mac, Apple Intelligence enabled, and its model downloaded. Offline checks and text tools do not require the AI model.

1. Download this repository or clone it.
2. From the project folder, run:
   ```sh
   ./build-app.sh
   open "$HOME/Applications/Just Type It.app"
   ```
3. Allow **Accessibility** in System Settings → Privacy & Security, then leave **Check in All Apps** enabled. Choose languages from the menu-bar icon. Login launch is optional.

The build script uses Apple's Command Line Tools and local signing. It asks an existing app to quit/save before replacing it; it does not force-kill a busy editor.

### Windows

Needs **64-bit Windows 10 version 2004+ or Windows 11**.

1. Download the latest **Windows x64 portable ZIP** from [Releases](https://github.com/stefanoromang/just-type-it/releases/latest).
2. Extract the ZIP before opening `JustTypeIt.exe`.
3. For generative actions, install/run [Ollama](https://ollama.com/) and a compatible local language model. For non-English spelling, install that language in Windows Settings.

> **Packaging honesty:** GitHub Actions was disabled for this account during recent releases. If that restriction remains, Windows downloads are portable ZIPs built locally—not a newly tested setup installer. The release notes state the actual result. An older setup EXE is not the latest version.

### What “where you type” can—and cannot—mean

Word and Chrome text/search/rich-text fields have repeatable live tests. Outlook has compatibility regression tests. There is no claim that every field in every app works. Canvas editors such as Google Docs may need screen-reader/accessibility mode. Protected/password fields and browser URL bars remain excluded. Terminals/code editors are excluded by design.

## Privacy, without the tiny-font surprise

- Grammar rules, offline tools, and document editing run locally.
- Mac AI uses Apple Intelligence's on-device model. Windows AI talks to the configured local Ollama service (default: localhost).
- Saved writing and settings stay in `~/Library/Application Support/JustTypeIt` on Mac, or `%LOCALAPPDATA%\JustTypeIt` on Windows.
- The optional online originality search opens/sends selected phrases to search providers only when you request it. It is not an exhaustive plagiarism database or a legal originality guarantee.
- No app account, telemetry pipeline, or cloud synchronization was added.
- AI output can be wrong. Numeric/ID/link protection is a conservative safeguard, not proof of truth or meaning preservation.

## The “does it actually work?” corner

We keep examples that must be caught **and** correct sentences that must be left alone. Tests cover UTF-16 offsets, stale edits, protected details, undo, language routing, and native UI controls—not just whether a build finishes.

```sh
swift build -c release
.build/release/JustTypeIt --self-test --release-19
.build/release/JustTypeIt --self-test --editor-logic
.build/release/JustTypeIt --self-test --upgrade-22
dotnet test windows/JustTypeIt.Tests/JustTypeIt.Tests.csproj -c Release
```

Real-model checks are separate: `--self-test --release-19-ai`. They need a ready local model and check specific samples; they do not prove arbitrary language accuracy.

[Current feature evidence](docs/UPGRADE-1.9.md) · [1.8 review](docs/REVIEW-1.8.md) · [Cross-app test notes](docs/EVERYWHERE-1.6.1.md) · [Making changes](docs/MAKING-CHANGES.md) · [Earlier release history](docs/LEGACY-README.md)

## About the artwork

The new logo and app icon come from the image supplied by Stefano. The original is preserved in [`assets/brand`](assets/brand). The production icon crops the surrounding background and retains the notebook/keyboard illustration. See [brand notes](docs/BRAND.md) for reproducible assets and usage.

---

**Made by Stefano Roman Gunness.** Free to use, inspect, and improve under the [MIT License](LICENSE).

*Bring the idea. Keep the voice. Just Type It.*
