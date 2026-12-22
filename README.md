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
- **Switch the editor interface:** choose **English** or **Español** in Settings (on Mac, under General). This changes review and rewrite controls, not your writing languages. [What is translated / Qué se traduce](docs/INTERFACE-LANGUAGE.md).
- **Keep it local.** Apple Intelligence on Mac; optional Ollama on Windows. [Disable Ollama cloud features for local-only use](#windows)—localhost alone is not a privacy guarantee. No cloud AI account added by this app.

> **A sensible promise:** helpful checks, not infallibility. Supported apps must expose editable text and word positions. AI can make mistakes; review important writing.

### At a glance

**Desktop development build (2.0.1):** Keep the draft in the center and review suggested edits alongside it. The app keeps its Just Type It name, transparent notebook icon, free offline tools, and optional local AI. No subscription, Grammarly account, or connection to Grammarly is required. The latest published release downloads below are still 1.9.

**Performance in 2.0.1:** Mac spends less time splitting text into words, and Windows skips unnecessary scanning when positioning underlines and corrections. See the [before/after measurements and reproducible benchmarks](docs/PERFORMANCE-2.0.1.md).

Start with **How to use** in Mac Settings or the Windows editor's Help menu. You can set [English or Spanish for the main interface](docs/INTERFACE-LANGUAGE.md) separately from your proofreading languages. Some advanced screens still use English.

**Choose your look:** open **Settings → General → Appearance** on Mac or **Settings → Appearance** in the Windows editor. Choose **Light** or **Dark** for the green writing workspace, **SR Mode Light** for red and blue on pale blue-white, or **SR Mode Dark** for red and yellow on black. **System** follows your device. The choice is saved on that computer.

From the Windows desktop run: [Light](docs/screenshots/windows-editor-light.png) · [Dark](docs/screenshots/windows-editor-dark.png) · [SR Mode Light](docs/screenshots/windows-editor-sr-mode-light.png) · [SR Mode Dark](docs/screenshots/windows-editor-sr-mode-dark.png).

| | What you get |
|---|---|
| **Current release** | [Just Type It 1.9](https://github.com/stefanoromang/just-type-it/releases/tag/v1.9) |
| **Creator and license** | Stefano Roman Gunness · [MIT](LICENSE) · source available |
| **Applications** | Native Swift/SwiftUI app for Mac; C#/.NET 10 desktop app for Windows |
| **Core workflow** | Automatic checks in supported text fields, click-to-review corrections, and selected-text rewriting |
| **Writing actions** | **33 built-in actions**, with **7 customizable Quick Action buttons** |
| **Language defaults** | English and Spanish enabled together; **27 selectable language entries**, including two Portuguese variants |
| **Offline tools** | Grammar rules, system spelling where available, and **10 text-formatting tools** |
| **Local AI** | Apple Intelligence on Mac; an optional installed Ollama model on Windows |
| **Design in current source** | Transparent notebook-and-keyboard icon, a quiet writing canvas, green action controls, and a separate suggestion column on Mac and Windows |
| **Accounts and subscriptions** | No Just Type It account or app subscription required; local-AI hardware/model requirements still apply |

**Explore:** [Detailed features](#the-full-writing-toolkit) · [All writing actions](#all-33-writing-actions) · [Languages](#languages-with-the-details-that-matter) · [Mac vs Windows](#mac-and-windows-what-is-shared) · [Setup](#get-it-running) · [Troubleshooting](#when-the-underlines-dont-show-up) · [Privacy](#privacy-without-the-tiny-font-surprise) · [Test evidence](#the-does-it-actually-work-corner)

## A little tour

![Development build: a draft in the center and two actionable correction cards on the right](docs/screenshots/desktop-2-light.png)

The screenshot above is from the redesigned native Mac editor. Compare [Dark](docs/screenshots/desktop-2-dark.png), [SR Mode Light](docs/screenshots/desktop-2-sr-light.png), and [SR Mode Dark](docs/screenshots/desktop-2-sr-dark.png). The earlier screenshots below show **version 1.9** with synthetic demo text; its rewrite screen includes actual local-AI output. See the [desktop option comparison](docs/DESKTOP-COMPARISON.md) for the baseline used for the redesign.

### Your writing, with a friendly second pair of eyes
![Just Type It writing workspace, branded sidebar and review panel](docs/screenshots/workspace-dark.png)

### Same clarity, sunny-side up
![Light appearance of the native Just Type It workspace](docs/screenshots/workspace-light.png)

### Pick the tone. Keep the final say.
![Rewrite actions and an editable generated preview](docs/screenshots/rewrite-preview.png)

### Less noise. More words.
![Focus writing view](docs/screenshots/focus-writing.png)

### The story behind it
![The three-step creator mission shown inside Just Type It](docs/screenshots/story-behind-it.png)

<a id="why-stefano-built-it-in-three-little-steps"></a>

## The story behind it

**Why Stefano Roman Gunness built Just Type It, in 3 steps.**

The mission is simple: give good ideas a clearer way forward.

### 1. Start with the idea.
Your next opportunity may begin with a single message. Just Type It is built to help you move beyond hesitation, get the first draft down, and focus on what you want to say.

### 2. Make clarity a daily advantage.
Bring writing support into your everyday work. Review grammar, refine your tone, and write in English and Spanish—with suggestions in supported apps, closer to the moment you need them.

### 3. Move forward. Stay yourself.
Professional should never mean impersonal. Choose the changes that serve your message and keep your voice. Free and open source, Just Type It puts you—not the assistant—in charge.

**Start with one message. Make it clearer. Make it yours.**

[Try Just Type It →](#get-it-running)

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

## The full writing toolkit

### 1. A second pair of eyes, right where you write

The live checker reads the **focused, supported editing field** through the operating system's accessibility APIs. It looks for mistakes after a short pause, draws underlines where word positions are available, and offers a badge for reviewing suggestions. A slower local-AI pass can add context-sensitive corrections after the quick checks.

- **Spelling and commonly confused words:** examples include *recieved → received*, *their/there/they're*, *your/you're*, and *affect/effect*.
- **Grammar:** subject–verb agreement, verb forms, articles, pronoun forms, and other patterns covered by the built-in rules and system checker.
- **Punctuation and mechanics:** apostrophes, spacing, repeated punctuation, capitalization, and selected comma/hyphen patterns.
- **Optional style feedback:** clarity, wordiness, passive voice, hedging, engagement, inclusive language, and English spelling consistency. Many style checks are English-specific, not multilingual guarantees.
- **Reviewable explanations:** see the original wording, proposed fix, and reason. Accept a fix, dismiss it, or add a spelling term to your personal dictionary.
- **Conservative autocorrect:** a small English typo list can correct obvious mistakes after keyboard idle time. Ambiguous real words are left for review; autocorrect can be disabled.
- **Pause and exclusions:** both platforms let you pause checking globally or turn cross-app checking off. In the redesigned Mac and Windows apps, settings also let you exclude individual apps. Published Windows 1.9 has only the global control. Secure controls and built-in excluded applications are not treated as drafts.

Suggestions are organized into **Correctness, Clarity, Engagement, and Delivery**. A suggestion count or writing score describes the checks that ran—it is not a certificate that a message is correct, safe, or ready to send.

### 2. Make the suggestion list work for you

The review panel keeps the fix in view and moves advanced controls into **Review options**:

- Search original wording, proposed corrections, titles, and explanations.
- Filter by category, choose correctness-only focus, or show AI suggestions only.
- Sort by priority or follow document order.
- Navigate previous/next suggestions without hunting through a long document.
- Apply visible suggestions in a batch, or fix visible correctness issues only. Stale and overlapping edits are guarded rather than blindly applied.
- Copy an individual correction without editing the document. For a deletion suggestion, the copy text explains what to remove.
- Clear filters when the list has no matching results. **“No matches” is different from “no suggestions.”**

### 3. Rewrites that ask permission before taking the wheel

Select a passage and open Rewrite. The default seven buttons are **Professional, Enthusiastic, Casual, Shorter, Fix Grammar, Translate to Spanish, and Translate to English**. Use **Customize…** to change any slot; use **More styles…** for the complete collection.

On **Mac**, expand the original passage and **See changes** comparison when needed. **Windows** shows an abbreviated original preview (up to 240 characters), not an expandable original or change comparison; compare longer passages in the source app before replacing. Both platforms offer an **editable result**: adjust it, request another version, copy it, or replace the selected passage. One result is requested first instead of waiting for several alternatives.

**Important boundaries:**
- Rewrite requests accept at most **6,000 UTF-16 code units**—roughly 6,000 simple characters; emoji and some other characters can count as more than one. Choose a shorter selection for longer documents.
- The shared source snapshot and target are checked before cross-app replacement. If they cannot be verified, supported fallback paths copy the result and explain how to paste it yourself instead of guessing where it belongs.
- Translation always protects detected numeric details, mixed letter/number IDs, links, and email addresses. **English + Spanish** validates those details separately in both labelled sections.
- Optional protection extends to other rewrites. Exact matching can reject a legitimate number-format change or reordered details; it does **not** prove names, meaning, tone, or facts were preserved.
- New AI actions are prompts to the local model, not independently trained specialist agents. Results vary with model and context.

### All 33 writing actions

| Family | Available actions |
|---|---|
| **Polish and clarity** | Improve it · Fix grammar only · Clearer · Simpler · Shorter · Longer |
| **Tone and voice** | More professional · More casual · More enthusiastic · Friendlier · More confident · More formal · More diplomatic · More persuasive · More empathetic · More direct |
| **Structure and decisions** | Bullet points · Summarize · Extract action items · Executive summary · Meeting agenda |
| **Messages for real work** | Write a reply · Email subject · Write a follow-up · Politely decline · Welcome message · Thank-you message · Customer-support reply · Social post |
| **Understand the edit** | Explain a correction |
| **Language** | Translate to Spanish · Translate to English · English + Spanish |

You can also enter a **custom instruction**. Translation and creative generation require a working local AI model. Without AI, Mac offers rule-based **Fix Grammar, Shorter, and Confident** transformations; Windows additionally offers limited rule-based **Improve, Professional, Formal, Casual, and Clearer** transformations, with language-dependent restrictions. Offline transformations are narrower than their AI counterparts.

### 4. Ten small text tools, zero model waiting

Use **Writing tools** on selected text—or the whole document when nothing is selected:

| Tool | Useful for | Know before you click |
|---|---|---|
| Sentence case | Resetting an all-caps passage to sentence-style capitalization | Intentionally lowercases other letters, including names and acronyms |
| Title Case | Quick headings and labels | A mechanical conversion, not an editorial title-style guide |
| UPPERCASE / lowercase | Deliberate case changes | These are formatting tools, not grammar advice |
| Tidy spaces | Repeated spaces and tabs | Preserves line breaks but changes horizontal spacing |
| Compact blank lines | Excess empty lines between paragraphs | Normalizes CRLF line endings and keeps a paragraph break |
| Sort lines A–Z | A quick list cleanup | Case-insensitive ordering; deliberately reorders lines |
| Remove duplicate lines | Repeated list entries | Exact matches; preserves the first occurrence and distinguishes case |
| Lines to bullets | A plain-text list | Replaces recognized existing list markers; skips empty lines |
| Lines to numbered list | Sequential steps | Renumbers recognized line items from 1; skips empty lines |

These edits happen locally and can be undone in the editor. Save important work before large formatting or line-order changes.

### 5. A comfortable place to finish the thought

- **Focus writing view:** removes the review area without replacing the Mac editor instance or its text. Return using the visible exit control or the focus shortcut.
- **Word target:** a saved editor-wide goal with bounded progress. It is not a separate goal stored in every document.
- **Adjustable text size:** Mac 12–28 pt options; Windows 10–24 pt options. Text size changes do not rewrite your content.
- **Suggestion report:** save the visible suggestions as Markdown, including original text, proposed corrections, explanations, and AI labels.
- **Writing metrics:** word/character counts, estimated reading time, readability, scores, and tone hints. Interpret these as approximate writing signals, especially outside English.
- **Mac document library:** create, search, duplicate, import, and export documents with saved writing goals and ignored suggestions. Windows keeps a local draft and offers file open/save.

### 6. A final check before the message leaves home

**Ready to send?** provides reminders about:

| Reminder | What it actually checks |
|---|---|
| Unresolved correctness suggestions | Current checker results, not every possible error |
| Attachment mentions | English/Spanish phrases such as “attached” or “te adjunto”; it cannot inspect actual attachments |
| Unfinished placeholders | Recognized template fields such as `[Nombre]` or `{{company}}` |
| Ambiguous numeric dates | Patterns that could mean different day/month orders; it does not infer the intended date |
| Harsh wording | Selected English/Spanish words and phrases; it cannot fully judge relationships or intent |
| Promised-but-missing links | A small phrase set with no recognized URL in the message |
| Shouting, long messages, long paragraphs | Heuristic readability/tone hints; paragraphs over 120 words get a reminder |

It does not send messages, inspect recipients, certify attachments, or guarantee that a message is ready.

<a id="languages-with-the-details-that-matter"></a>

## Languages—with the details that matter

**English and Spanish are enabled together by default.** The fast checker selects a language per paragraph from the enabled entries, with English as the fallback when enabled and the text is unclear. Short or mixed-language paragraphs can be misidentified. Mac uses Apple's language recognizer; Windows uses a lightweight offline detector, so detection is not identical across platforms.

| Group | Selectable entries |
|---|---|
| **English and Spanish** | English · Spanish |
| **Italian and Portuguese** | Italian · Portuguese (Brazil) · Portuguese (Portugal) |
| **Western and Northern Europe** | French · German · Dutch · Swedish · Danish · Norwegian · Finnish |
| **Central, Eastern, and Southeastern Europe** | Polish · Czech · Romanian · Hungarian · Greek · Russian · Ukrainian · Bulgarian |
| **Other entries** | Turkish · Indonesian · Vietnamese · Hindi · Arabic · Hebrew · Korean |

The menu contains **27 entries, counting the two Portuguese variants separately**. English varieties include American, British, Canadian, Australian, and Indian English.

- **English has the deepest handwritten grammar/style coverage.**
- **Spanish adds dedicated rules** for selected accent distinctions, *haber*, *hay/ahí*, gender, *dequeísmo/queísmo*, contractions, punctuation, and common misspellings.
- **Other languages rely on available system dictionaries, applicable mechanics checks, and local-model capability.** Selecting a language does not install a dictionary or guarantee English-level grammar coverage.
- Windows spelling needs the relevant installed language support. AI language support depends on the installed model or Apple's supported on-device languages; the language menu is not a promise that every AI action works equally well in all 27 entries.

<a id="mac-and-windows-what-is-shared"></a>

## Mac and Windows—what is shared?

| Capability | Mac | Windows |
|---|---|---|
| Native technology | Swift / SwiftUI / AppKit | C# / .NET 10 / Windows Forms / UI Automation |
| Automatic checking in supported apps | Accessibility-based live checker | UI Automation-based live checker |
| Pause checking | Global and per-app pause | Global pause; redesigned builds also offer an app block list |
| Quick grammar rules | Mac rules and system spelling/grammar | Shared exported rules and Windows system spelling |
| Local AI proofreading and writing actions | Apple Intelligence, when available | Optional installed Ollama service and model |
| Seven customizable actions / 33-action collection | Yes | Yes |
| Ten text tools, word target, text size, report export, focus view | Yes | Yes |
| Dictionary / terminology | Personal dictionary; editable style guide and brand voice controls | Personal dictionary; not the same settings interface as Mac |
| Main editing workflow | Multi-document library | Persisted draft with file open/save |
| Appearance in redesigned builds | System, Light, Dark, SR Mode Light, SR Mode Dark | Same five choices; Windows high contrast takes precedence |
| Extra workspaces | Tone, Scores, AI Write, Agents, Integrity | Not full parity with these Mac panels |

### Mac-only extra workspaces

The Mac app also includes draft generation, document chat, outlines, brainstorming, writing continuation, reader-reaction prompts, rubric-based AI feedback, paraphrasing, and other review prompts. These depend on Apple Intelligence and are assistive estimates—not verified expert opinions or grading guarantees.

The **Integrity** workspace offers local comparison with your other documents or a pasted source, an explicitly requested web originality search, citation formatting (APA 7, MLA 9, Chicago), and writing-pattern signals labelled as AI-text detection. URL citation autofill and web comparison make network requests when invoked. **An originality percentage is limited to compared sources; AI-style signals cannot establish authorship.** Do not use them as proof of plagiarism or misconduct.

## Get it running

### Mac

Needs **macOS 26 or later**. Apple Intelligence features need an eligible Mac, Apple Intelligence enabled, and its model downloaded. Offline checks and text tools do not require the AI model.

1. Install Apple's Command Line Tools if they are not already available: `xcode-select --install`. Download this repository or clone it:
   ```sh
   git clone https://github.com/stefanoromang/just-type-it.git
   cd just-type-it
   ```
2. From that project folder, build and install:
   ```sh
   ./build-app.sh
   open "$HOME/Applications/Just Type It.app"
   ```
3. Allow **Accessibility** in System Settings → Privacy & Security, then leave **Check in All Apps** enabled. Choose languages from the menu-bar icon. Login launch is optional.

The app is installed at `~/Applications/Just Type It.app`. The build script uses Apple's Command Line Tools and a stable local signing identity; this is not an Apple-notarized distribution package. It asks an existing app to quit/save before replacing it and stops if the app cannot exit; it does not force-kill a busy editor.

### Windows

Needs **64-bit Windows 10 version 2004+ or Windows 11**.

Choose either download from [Releases](https://github.com/stefanoromang/just-type-it/releases/latest):

- **Installer:** `JustTypeIt-Setup-1.9.0.exe` for the version 1.9 setup workflow.
- **Portable:** `JustTypeIt-1.9.0-win-x64-portable.zip`. Extract it before opening `JustTypeIt.exe`; do not run it from inside the ZIP.

The published Windows app is self-contained; a separate .NET installation is not needed just to run it. Building from source requires the **.NET 10 SDK**. For generative actions, install/run [Ollama](https://ollama.com/) and a compatible local language model. For non-English spelling, install that language in Windows Settings. The app does not download a model automatically.

**Keep Ollama local-only:** a `localhost` address alone does **not** guarantee on-device inference—Ollama can route cloud models through its local API. Set the Windows **user environment variable** `OLLAMA_NO_CLOUD` to `1`, fully quit/restart Ollama, and install a downloaded local model (for example, `ollama pull llama3.2`). See [Ollama's local-only instructions](https://docs.ollama.com/faq#how-do-i-disable-ollamas-cloud-features). This also disables Ollama cloud features for other applications using that service; Just Type It does not change your Ollama configuration automatically.

**Source fix after 1.9:** the current source rejects non-loopback endpoints, HTTP redirects, cloud-labelled models, and remote-model metadata. It rechecks `/api/show` before each prompt and sends no writing when local model metadata cannot be verified. **Published 1.9 downloads do not contain this fix.** If you use those downloads, disable Ollama cloud features as above or turn off AI until you build an updated version. This is not a guarantee against a modified/misreporting local service or a model changed between verification and generation; disabling cloud in Ollama provides the service-side safeguard.

The app lives in the **system tray**. Closing the editor leaves cross-app checking running; use the tray's Quit command to exit fully. A new launch can reopen the editor when the tray instance is already running.

> **Version 1.9 downloads are published:** both the setup EXE and portable ZIP are attached to the release. Mac regressions and Windows engine/native runtime checks passed for that release. Older release notes retain their historical packaging restrictions; they do not describe 1.9 availability.

### Build or update from source

Keep local changes safe before pulling repository updates. The standard build paths are:

```sh
# Mac — from the repository root
./build-app.sh

# Windows — from the repository root, with .NET 10 SDK
dotnet build windows/JustTypeIt/JustTypeIt.csproj -c Release
dotnet publish windows/JustTypeIt/JustTypeIt.csproj -c Release -r win-x64 --self-contained true -o windows/dist/JustTypeIt
```

### Weekly application updates

**Version 1.9 cannot update itself.** A one-time upgrade to an updater-enabled build is required. From then on the app checks for newer stable releases roughly every seven days while running, or catches up when reopened. Checking an update never sends your document. An eligible update is downloaded and verified before installation; editing is not interrupted for a scheduled restart.

| Platform | When a verified update installs | Control and prerequisites |
|---|---|---|
| macOS | On normal quit after staging | Menu bar → **Weekly App Updates**. Requires an available signed Mac feed and archive. See [Mac updates](docs/MAC-UPDATES.md). |
| Windows | On the next app startup after staging | Tray → **Install weekly updates**. Requires a registered, non-elevated per-user Setup installation with the publisher's key. Portable ZIPs update manually. See [Windows updates](windows/UPDATES.md). |

The updater is free. A working client alone does not publish a release: until the publisher signs and publishes a newer package, the installed version stays in place. See [Making changes](docs/MAKING-CHANGES.md) for the build workflow.

### What “where you type” can—and cannot—mean

Word and Chrome text/search/rich-text fields have repeatable live tests. Outlook has compatibility regression tests. There is no claim that every field in every app works. Canvas editors such as Google Docs may need screen-reader/accessibility mode. Protected/password fields and browser URL bars remain excluded. Terminals/code editors are excluded by design.

Excel support depends on the text exposed **while a cell is being edited**; the app is not a spreadsheet-wide checker. Browser use is a native accessibility integration, not a bundled Chrome extension. A third-party editor or app update can change what text and positions are exposed.

## When the underlines don't show up

| What you see | What to check |
|---|---|
| Nothing happens anywhere | Open Just Type It and enable **Check in All Apps**. Check the global pause and any per-app exclusions. On published Windows 1.9, only the global pause is available. |
| Mac says permission is needed | Enable the installed Just Type It app under **System Settings → Privacy & Security → Accessibility**. Return to an ordinary editable text field. |
| Mac shows a protected/unsupported field | Check the menu-bar field status. Password controls, URL bars, and some custom/canvas editors are intentionally unavailable. Do not remove security protections to force a connection. |
| Rules work, but AI does not | On Mac, check Apple Intelligence eligibility, enablement, and model readiness. On Windows, check that local Ollama is running with a downloaded compatible model. Current source blocks cloud/remote models and unverifiable local metadata; rules still work without AI. |
| A language produces too many flags | Enable the languages you actually write in. Windows also needs the relevant system dictionary. Short, mixed-language paragraphs can be misidentified. |
| AI-only view is empty | AI may be unavailable, disabled, still reviewing, or may not have added a suggestion. Clear the source filter to see rule-based advice. |
| No suggestions match a search | Clear search/category/source filters. Filtered-out results are not a clean bill of health for the document. |
| A rewrite returns no result | Try a shorter selection. The text may already be correct, the model may be unavailable, or protected details may have changed and caused rejection. |
| Replacement goes to the clipboard instead | The original draft or target could not be verified. Review the result and paste deliberately into the correct selection. |
| A shortcut is unavailable | Another application may have registered it. Use the app or menu-bar/tray controls. Some keyboard layouts also interpret Ctrl+Alt as AltGr. |

**Keep the last step human:** neither the green badge nor a high score guarantees that every mistake was found. A pre-send reminder cannot see attachments, and the assistant cannot know your intended facts or recipient relationship.

## Privacy, without the tiny-font surprise

- Grammar rules, offline tools, and document editing run locally.
- Mac AI uses Apple Intelligence's on-device model. Windows AI uses Ollama (default: localhost), but **Ollama can send prompts to cloud models even at localhost**. Disable its cloud features with `OLLAMA_NO_CLOUD=1` and restart Ollama for local-only use. Current source adds model/endpoint checks; published 1.9 downloads predate those checks (see Windows setup above).
- Other applications and the operating system have their own data handling. “Local-first” is not a promise about Word, browser sites, Apple/Windows services, or a modified/misreporting Ollama service. The client cannot independently prove what that service does with a prompt.
- Saved writing and settings stay in `~/Library/Application Support/JustTypeIt` on Mac, or `%LOCALAPPDATA%\JustTypeIt` on Windows.
- In the Mac Integrity workspace, **Check web + documents** submits candidate sentence excerpts from the current text to DuckDuckGo and fetches found pages. Citation autofill fetches the URL you enter. These actions use the network when requested; avoid them for confidential text unless you intend to share those excerpts or URLs. **Offline only** compares supplied/local sources without the web search.
- No app account, telemetry pipeline, or cloud synchronization was added.
- AI output can be wrong. Numeric/ID/link protection is a conservative safeguard, not proof of truth or meaning preservation.
- Suggestion reports contain original wording and proposed corrections. Screenshots/reports you export can expose writing if you share them; the app does not automatically publish them.

## The “does it actually work?” corner

We keep examples that must be caught **and** correct sentences that must be left alone. Tests cover UTF-16 offsets, stale edits, protected details, undo, language routing, and native UI controls—not just whether a build finishes.

```sh
swift build -c release
.build/release/JustTypeIt --self-test --release-19
.build/release/JustTypeIt --self-test --editor-logic
.build/release/JustTypeIt --self-test --upgrade-22
.build/release/JustTypeIt --self-test --errors Tests/error-corpus.txt --corpus Tests/clean-corpus.txt
.build/release/JustTypeIt --self-test --errors Tests/hard-errors.txt --corpus Tests/clean-tricky.txt
.build/release/JustTypeIt --self-test --errors Tests/spanish-errors.txt --corpus Tests/spanish-clean.txt
zsh scripts/test-outlook-compatibility.sh
dotnet test windows/JustTypeIt.Tests/JustTypeIt.Tests.csproj -c Release
```

Real-model checks are separate: `--self-test --release-19-ai`. They need a ready local model and check specific samples; they do not prove arbitrary language accuracy.

**Post-1.9 privacy regression checks:** the privacy-fix build passed **167 engine tests**, including 30 added cases for cloud/remote model rejection, mixed local/cloud lists, per-request metadata changes, unavailable/malformed metadata, HTTP redirects, and non-local endpoints. Fake-server checks verify that blocked models receive no writing and offline grammar tools still work. These are transport/security checks, not real-model language evaluation; the version 1.9 evidence below remains historical.

### Recorded version 1.9 evidence—not a universal accuracy score

| Check | Recorded result | What it does not prove |
|---|---|---|
| English error corpora | **64/64 + 46/46** examples caught | Correctness on all English text or identical system results on every OS version |
| Spanish error corpus | **38/38** examples caught | Complete Spanish grammar coverage across every dialect/context |
| Correct-writing corpora | No correctness flags in the tested sets | Zero false positives in everyday writing |
| Windows engine tests | **137 passed** | Real-model language quality or every Windows app's compatibility |
| Windows runtime | Editor search, batch fix/undo, text tools, size/focus controls, Notepad correction, selection safety, clipboard checks passed | A physical-screen visual review or exhaustive DPI/accessibility matrix |
| Mac native UI | Light/dark rendering, search, correction control, focus/editor preservation, text-size changes checked | A full accessibility certification |
| Mac live integration | Word and Chrome correction flows, AI-only sample, and seven TextEdit typing checks passed | Every Google, Office, or third-party field working reliably forever |
| Real Apple Intelligence samples | Six new writing actions returned checked sample output | Factual truth, complete meaning preservation, or absence of hallucinations |
| Warmed engine speed | About **1 ms email / 4 ms page / 14 ms 2,800-word text / 19 ms after appending text** in a recorded development run | Cold-start time, AI response time, visible-suggestion latency, or superiority to competitors |

The project uses operating-system spelling/grammar, handwritten patterns, language detection, and local-model prompts. Test results document particular cases; they are not trained-model evaluation across a representative market dataset.

### For contributors and curious readers

| Path | Purpose |
|---|---|
| `Sources/JustTypeIt/` | Mac interface, local engine, AI prompts, accessibility edits, and self-tests |
| `windows/JustTypeIt/` | Windows interface, live UI Automation integration, settings, and runtime tests |
| `windows/JustTypeIt.Core/` | Shared-rule Windows engine, writing tools, local Ollama transport, and exported `rules.json` |
| `windows/JustTypeIt.Tests/` | Cross-platform .NET regression tests |
| `Tests/` | Error/clean-writing corpora, accessibility fixtures, and a local browser writing page |
| `assets/brand/` | Supplied original logo and production PNG |
| `docs/screenshots/` | Native Mac screenshots using synthetic text; the earlier story capture is retained for reference |
| `scripts/` | Icon preparation, local signing, screenshot capture, and live-test scripts |
| `.github/workflows/` | Mac build/regressions and Windows engine/runtime/package jobs |

The Windows `rules.json` is exported from the Swift rule data. If rules change, refresh it using `--self-test --export-rules windows/JustTypeIt.Core/rules.json`; the Mac workflow checks for drift. Rebuild screenshots with `zsh scripts/capture-screenshots.sh`, using demo content only. Do not publish private documents or clipboard contents in screenshots, logs, or reports.

When reporting a problem, include the app version, OS version, target app/field, enabled languages, and a **non-sensitive** example with the expected result. Describe whether the problem is detection, an underline position, the proposed wording, or applying the change. Do not include passwords, confidential messages, or personal customer data.

[Current feature evidence](docs/UPGRADE-1.9.md) · [1.8 review](docs/REVIEW-1.8.md) · [Cross-app test notes](docs/EVERYWHERE-1.6.1.md) · [Making changes](docs/MAKING-CHANGES.md) · [Earlier release history](docs/LEGACY-README.md)

## About the artwork

The new logo and app icon come from the image supplied by Stefano. The original is preserved in [`assets/brand`](assets/brand). The production icon crops the surrounding background and retains the notebook/keyboard illustration. See [brand notes](docs/BRAND.md) for reproducible assets and usage.

---

**Made by Stefano Roman Gunness.** Free to use, inspect, and improve under the [MIT License](LICENSE).

*Bring the idea. Keep the voice. Just Type It.*
