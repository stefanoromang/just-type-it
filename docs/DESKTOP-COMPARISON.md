# Desktop writing controls: Grammarly and Just Type It

## Changes since the 1.9 comparison

The redesigned Mac and Windows workspaces use a document-centered review layout, green primary actions and the transparent Just Type It notebook icon. Both now have an app exclusion list, System/Light/Dark appearance selection, separate settings for selection assistance and supported mail drafts, optional sentence-level grouping, and feedback/report links. **Writing activity** counts edits in the open editor session. It does not establish who wrote a document. An interface-language preference is separate from the languages used to check a draft.

The email control offers a reply action on selected text in an editable mail field; it does not read the inbox or send a message. There is no Grammarly account requirement, replica account service, or Superhuman Go integration. The installed Grammarly UI did not expose enough evidence to compare every account or paid feature. No claim of identical services or higher accuracy follows from visual similarity.

## Baseline: version 1.9 on macOS

Grammarly Desktop 1.219.1 shows separate switches for help with selected text and with email replies. In Just Type It, you can show a rewrite button beside selected text and choose **Write a reply** yourself. That is a reply command, not evidence of an automatic prompt in an inbox.

**Scope:** The Grammarly column records a previous local observation of its normal UI. The Just Type It column describes the macOS [1.9, build 12](../build-app.sh) source at `1760410`, not a live test or a claim about Windows. Grammarly’s Account and Block List contents, live email behavior, and gated surfaces were not inspected. A visible label establishes that a control exists, not what happens after you use it.

| Grammarly: observed control | Just Type It: what the source shows |
|---|---|
| Open Grammarly; Show while writing; Quit | [Menu bar](../Sources/JustTypeIt/App.swift): **Open Just Type It**, **Check in All Apps**, and **Quit Just Type It**. Check in All Apps controls checking, not just visibility; [the checker](../Sources/JustTypeIt/Everywhere.swift) skips fields it cannot access. |
| Settings: Customization, Account, Block List | [Settings](../Sources/JustTypeIt/SettingsView.swift) separates General, Dictionary, Style Guide, Snippets, Everywhere, and Our story. Under Everywhere, you can resume paused apps; the menu bar lets you pause the current app. No Account tab appears. The scope of Grammarly’s Block List is unknown. |
| Give Feedback; Report issue | Neither action appears in the [Just Type It menu bar](../Sources/JustTypeIt/App.swift). |
| Separate text-selection and email-reply switches | [Everywhere settings](../Sources/JustTypeIt/SettingsView.swift) lets you show or hide the selection button. **Write a reply** is a [rewrite action](../Sources/JustTypeIt/RewriteAnywhere.swift). **Warn before sending** checks the outgoing draft; it does not draft a reply. No separate automatic email-reply switch was found. |
| Tone detection | **Show tone emoji** controls the badge in other apps. The [tone classifier for the badge](../Sources/JustTypeIt/Proactive.swift) uses English word lists. The observation does not establish how Grammarly detects tone. |
| Bundle corrections in the same sentence | Just Type It offers individual [suggestion cards](../Sources/JustTypeIt/IssueCard.swift) and an [Accept All Suggestions command](../Sources/JustTypeIt/App.swift). Applying all suggestions is not a per-sentence bundle; no corresponding bundle switch was found. |
| Display Language; I write in; Appearance | [Writing languages and English variety](../Sources/JustTypeIt/SettingsView.swift) configure checking, not the interface language. [Colors](../Sources/JustTypeIt/Brand.swift) respond to the macOS light or dark appearance. No in-app display-language or appearance picker was found. |
| Use Superhuman Go | No matching integration control was found. [The checker](../Sources/JustTypeIt/Everywhere.swift) recognizes Superhuman as a mail app when choosing writing goals; that does not enable Superhuman Go. |
| Launch at startup | **Launch at Login** [registers the installed app](../Sources/JustTypeIt/LoginItem.swift) with macOS to start when you sign in. |
| Authorship | The [Integrity panel](../Sources/JustTypeIt/IntegrityPanel.swift) offers source comparison, AI-text assessment, and citations. These analyze text; they do not establish who wrote it. Grammarly’s Authorship behavior was not verified. |
