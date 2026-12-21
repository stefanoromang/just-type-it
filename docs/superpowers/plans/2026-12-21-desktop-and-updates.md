# Desktop workspace and weekly updates

**Goal:** Bring the familiar Grammarly desktop review layout to the free Mac and Windows apps, keeping the Just Type It name and transparent notebook icon. Fetch and stage eligible application updates weekly without interrupting writing.

**Design decision:** Use the existing native SwiftUI/AppKit and WinForms editors. Put the document in the middle and actionable suggestions beside it, using neutral surfaces and green actions. The user chose this treatment over the Personal red/yellow palette. See [the observed settings inventory](../../DESKTOP-COMPARISON.md) for the scope of the comparison.

| Work | Acceptance check |
|---|---|
| Preserve the writing workspace | Open a synthetic draft, review, accept, undo, change focus and return without replacing the editor or losing text. Verify the bundled icon retains transparency. |
| Make settings discoverable | Exercise app exclusions, separate selection/reply options, grouping, language and appearance. Keep tools usable without a subscription; accurately describe local AI and accessibility prerequisites. |
| Schedule updates | Enable automatic checks every seven days. Apply only authenticated newer releases for the installed platform; offline or missing feeds leave the working installation intact. Expose an opt-out. |
| Protect work during an update | Stage before replacing; defer installation while a draft is in use. Verify package, publisher, version and failure handling with synthetic fixtures. |
| Handoff | Build both targets, install and exercise the Mac application, report Windows runtime coverage and any release/signing requirements separately. Do not replace published releases without approval. |
