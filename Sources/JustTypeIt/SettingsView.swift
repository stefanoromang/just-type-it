// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import SwiftUI
import UniformTypeIdentifiers

enum WritingAppearance: String, CaseIterable {
    case system = "System", light = "Light", dark = "Dark", srLight = "SR Mode Light", srDark = "SR Mode Dark"
    static let key = "writingAppearance"

    @MainActor func select() {
        UserDefaults.standard.set(rawValue, forKey: Self.key)
        WritingTheme.shared.set(self)
    }

    @MainActor func apply() {
        switch self {
        case .system: NSApp.appearance = nil
        case .light, .srLight: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark, .srDark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

@MainActor final class WritingTheme: ObservableObject {
    static let shared = WritingTheme()
    @Published private(set) var mode = WritingAppearance(rawValue: UserDefaults.standard.string(forKey: WritingAppearance.key) ?? "") ?? .system

    func set(_ mode: WritingAppearance) {
        mode.apply()
        self.mode = mode
    }
}

private enum SettingsPage: String, CaseIterable {
    case general = "General", writing = "Writing preferences", dictionary = "Dictionary", style = "Style guide", snippets = "Snippets", everywhere = "Everywhere", feedback = "Feedback", story = "Our story"

    case howTo = "How to use"

    var icon: String {
        switch self {
        case .general: "gearshape"
        case .writing: "slider.horizontal.3"
        case .dictionary: "book"
        case .style: "textformat"
        case .snippets: "text.badge.plus"
        case .everywhere: "macwindow.on.rectangle"
        case .feedback: "bubble.left.and.bubble.right"
        case .story: "book.closed"
        case .howTo: "questionmark.circle"
        }
    }
}

struct SettingsView: View {
    @ObservedObject var store: Store
    private var ui: InterfaceLanguage { store.prefs.interfaceLanguage }
    @VState private var page: SettingsPage? = .general
    @ObservedObject private var theme = WritingTheme.shared
    private var appearance: WritingAppearance { theme.mode }

    var body: some View {
        HStack(spacing: 0) {
            List(SettingsPage.allCases, id: \.self, selection: $page) { item in
                Label(ui.text(item.rawValue), systemImage: item.icon).padding(.vertical, 5).tag(item)
            }.listStyle(.sidebar).scrollContentBackground(appearance.isSR ? .hidden : .automatic).frame(width: 188)
            Divider()
            VStack(alignment: .leading, spacing: 0) {
                Text(ui.text((page ?? .general).rawValue)).font(.title2.weight(.semibold)).foregroundColor(appearance.isSR ? appearance.secondaryAccent : nil).padding(20)
                Divider()
                switch page ?? .general {
                case .general: general
                case .writing: writing
                case .dictionary: dictionary
                case .style: styleGuide
                case .snippets: snippets
                case .everywhere: everywhere
                case .feedback: feedback
                case .story: ScrollView { OriginStory() }
                case .howTo: howTo
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: 772, height: 556).background(appearance.panel).tint(appearance.action)
        .foregroundColor(appearance.ink).scrollContentBackground(appearance.isSR ? .hidden : .automatic)
    }

    private var howTo: some View {
        Form {
            Section(ui.text("Review a draft")) {
                Text(ui.text("Type or paste in the editor. Choose a suggested replacement to accept it. Open Why this suggestion? to see the reason, or choose Dismiss there to keep your wording."))
            }
            Section(ui.text("Choose your languages")) {
                Text(ui.text("In Writing preferences, enable English, Spanish or both for checking. General → Interface language changes menu labels, not your draft."))
            }
            Section(ui.text("Use the seven Quick Actions")) {
                Text(ui.text("Select text and choose Rewrite. Without a selection, Rewrite uses the whole draft. The defaults are professional, enthusiastic, casual, shorter, grammar only, translate to Spanish and translate to English."))
                Text(ui.text("Choose Customize to change the seven buttons. Review the preview before choosing Replace. Press ⌘Z in the editor to undo an edit. Use Export document to save a file."))
            }
            Section(ui.text("Checking in other apps and updates")) {
                Text(ui.text("From the menu bar icon, choose Pause Checking for a break. To pause just one app, add it under Everywhere → Paused apps. Basic checks work without AI; optional on-device suggestions are in Writing preferences."))
                Text(ui.text("To change the weekly update setting, open the menu bar icon and choose Weekly App Updates."))
            }
        }.formStyle(.grouped)
    }

    private var general: some View {
        Form {
            Section(ui.text("Display")) {
                Picker(ui.text("Interface language"), selection: $store.prefs.interfaceLanguage) {
                    Text("English").tag(InterfaceLanguage.english)
                    Text("Español").tag(InterfaceLanguage.spanish)
                }.pickerStyle(.segmented)
                Text(ui.text("Advanced settings, rule explanations and some dialogs remain in English.")).font(.caption).foregroundStyle(.secondary)
                Picker(ui.text("Appearance"), selection: Binding(get: { appearance }, set: { $0.select() })) {
                    ForEach(WritingAppearance.allCases, id: \.self) { Text(ui.text($0.rawValue)).tag($0) }
                }.pickerStyle(.menu)
                Picker(ui.text("Editor text size"), selection: $store.prefs.editorFontSize) {
                    ForEach([12.0, 14, 16, 18, 20, 24, 28], id: \.self) { Text("\(Int($0)) pt").tag($0) }
                }
            }
            Section(ui.text("Startup")) {
                Toggle(ui.text("Launch at login"), isOn: Binding(get: { store.prefs.launchAtLogin }, set: { v in
                    store.prefs.launchAtLogin = v
                    LoginItem.set(v)
                }))
            }
            Section(ui.text("Writing assistance")) {
                Button(ui.text("Writing preferences…")) { page = .writing }
                Button(ui.text("Checking in other apps…")) { page = .everywhere }
            }
        }.formStyle(.grouped)
    }

    private var feedback: some View {
        Form {
            Section("GitHub Issues") {
                Link("Give feedback", destination: URL(string: "https://github.com/stefanoromang/just-type-it/issues/new?title=Feedback%3A%20")!)
                Link("Report an issue", destination: URL(string: "https://github.com/stefanoromang/just-type-it/issues/new?title=Bug%3A%20")!)
                Text("Opens a public issue form in your browser. Nothing from your draft is attached. Review what you write before posting.").font(.callout).foregroundStyle(.secondary)
            }
        }.formStyle(.grouped)
    }

    @AppStorage("showEditorSynonyms") private var showEditorSynonyms = true

    private var writing: some View {
        Form {
            Section(ui.text("Language")) {
                LabeledContent(ui.text("Writing languages")) { LanguageMenu(store: store).fixedSize() }
                Picker(ui.text("English variety"), selection: $store.prefs.dialect) {
                    ForEach(Dialect.allCases) { Text($0.label).tag($0) }
                }
            }
            Section("While typing") {
                Toggle("Autocorrect obvious typos", isOn: $store.prefs.autocorrect)
                Toggle("Show synonyms when I double-click a word in the editor", isOn: $showEditorSynonyms)
            }
            Section("Checks") {
                Toggle("AI full-sentence suggestions (Apple Intelligence, on-device)", isOn: $store.prefs.aiChecks)
                Toggle("Passive voice", isOn: $store.prefs.checkPassive)
                Toggle("Hedging and confidence", isOn: $store.prefs.checkHedging)
                Toggle("Inclusive language", isOn: $store.prefs.checkInclusive)
                Toggle("Consistency (spelling, numbers, dates, commas)", isOn: $store.prefs.checkConsistency)
                Toggle("Correctness only (hide style advice)", isOn: $store.prefs.correctnessOnly)
                Toggle("Protect numbers, links and email addresses in all rewrites", isOn: $store.prefs.preserveDetails)
            }
            Section("Default goals for new documents") {
                Picker("Intent", selection: $store.prefs.defaultGoals.intent) { ForEach(Intent.allCases) { Text($0.label).tag($0) } }
                Picker("Audience", selection: $store.prefs.defaultGoals.audience) { ForEach(Audience.allCases) { Text($0.label).tag($0) } }
                Picker("Formality", selection: $store.prefs.defaultGoals.formality) { ForEach(Formality.allCases) { Text($0.label).tag($0) } }
                Picker("Domain", selection: $store.prefs.defaultGoals.domain) { ForEach(Domain.allCases) { Text($0.label).tag($0) } }
            }
            if !AIEngine.available { Text(AIEngine.unavailableReason).foregroundStyle(.orange) }
        }
        .formStyle(.grouped)
    }

    @VState private var newWord = ""
    private var dictionary: some View {
        VStack(alignment: .leading) {
            Text("Words here are never flagged: names, brands, jargon.").foregroundStyle(.secondary)
            HStack {
                TextField("Add a word", text: $newWord).onSubmit { store.addToDictionary(newWord); newWord = "" }
                Button("Add") { store.addToDictionary(newWord); newWord = "" }.disabled(newWord.isEmpty)
            }
            List {
                ForEach(store.prefs.dictionary.sorted(), id: \.self) { w in
                    HStack { Text(w); Spacer(); Button { store.removeFromDictionary(w) } label: { Image(systemName: "minus.circle") }.buttonStyle(.borderless).accessibilityLabel("Remove \(w) from dictionary") }
                }
            }
        }.padding()
    }

    private var styleGuide: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Brand tone").font(.headline)
            TextField("e.g. Warm, confident and jargon-free. Use “we”, not “the company”.", text: $store.prefs.brandTone, axis: .vertical)
                .lineLimit(2...3)
            Text("Style rules").font(.headline)
            Text("Flag a term and suggest your team's preferred wording.").font(.caption).foregroundStyle(.secondary)
            List {
                ForEach($store.prefs.styleRules) { $r in
                    HStack {
                        TextField("Avoid", text: $r.avoid)
                        Image(systemName: "arrow.right")
                        TextField("Use", text: $r.use)
                        TextField("Note (optional)", text: $r.note)
                        Button { store.prefs.styleRules.removeAll { $0.id == r.id } } label: { Image(systemName: "trash") }.buttonStyle(.borderless).accessibilityLabel("Remove rule for \(r.avoid)")
                    }
                }
            }
            Button("Add rule") { store.prefs.styleRules.append(StyleRule(avoid: "", use: "", note: "")) }
        }.padding()
    }

    private var snippets: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Type a trigger in the editor and it expands into the full text.").foregroundStyle(.secondary)
            List {
                ForEach($store.prefs.snippets) { $s in
                    HStack(alignment: .top) {
                        TextField("Trigger", text: $s.trigger).frame(width: 90)
                        TextField("Text", text: $s.text, axis: .vertical).lineLimit(1...4)
                        Button { store.prefs.snippets.removeAll { $0.id == s.id } } label: { Image(systemName: "trash") }.buttonStyle(.borderless).accessibilityLabel("Remove snippet \(s.trigger)")
                    }
                }
            }
            Button("Add snippet") { store.prefs.snippets.append(Snippet(trigger: ";new", text: "")) }
        }.padding()
    }

    private var everywhere: some View {
        Form {
            Section("Check as you type in every app") {
                Toggle("Underline mistakes in Outlook, Gmail, Word, Google Docs, Slack, Notes and other apps", isOn: Binding(get: { store.prefs.checkEverywhere }, set: { v in
                    store.prefs.checkEverywhere = v
                    v ? Everywhere.shared.start() : Everywhere.shared.stop()
                }))
                Toggle("AI suggestions in other apps (Apple Intelligence, on-device)", isOn: $store.prefs.aiEverywhere)
                Toggle("Autocorrect obvious typos as you type (teh → the, dont → don't). ⌘Z undoes it.", isOn: $store.prefs.autocorrect)
                Toggle("Show tone emoji next to the suggestion badge", isOn: $store.prefs.showTone)
                Toggle("Show a rewrite button next to highlighted text (or press ⌃⌥R)", isOn: $store.prefs.rewriteButton)
                Toggle("Offer a reply when I select text in a supported mail draft", isOn: $store.prefs.offerEmailReply)
                Toggle("Warn before sending (missing attachment, harsh tone, long message)", isOn: $store.prefs.preSendCheck)
                Text("Click an underline to see the fix. The colored badge in the corner of the text box shows how many suggestions there are.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Paused apps") {
                if store.prefs.excludedApps.isEmpty { Text("No apps paused.").foregroundStyle(.secondary) }
                ForEach(store.prefs.excludedApps, id: \.self) { b in
                    HStack { Text(NSWorkspace.shared.urlForApplication(withBundleIdentifier: b)?.deletingPathExtension().lastPathComponent ?? b); Spacer()
                        Button("Resume") { store.prefs.excludedApps.removeAll { $0 == b } } }
                }
                Button("Add an app…") {
                    let picker = NSOpenPanel()
                    picker.allowedContentTypes = [.applicationBundle]
                    picker.directoryURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
                    guard picker.runModal() == .OK, let url = picker.url, let id = Bundle(url: url)?.bundleIdentifier,
                          !store.prefs.excludedApps.contains(id) else { return }
                    store.prefs.excludedApps.append(id)
                }
            }
            Section("Also") {
                Text("Highlight text in any app and press **⌃⌥R** (or click the ✨ button next to it) to rewrite it: more professional, casual, shorter, enthusiastic, and more.")
                Text("Select text in any app and press ⌃⌥G for the full checker in a panel, or right-click → Services → **Check with Just Type It**.")
            }
            Section("Permissions") {
                HStack {
                    Image(systemName: AXIsProcessTrusted() ? "checkmark.circle.fill" : "exclamationmark.circle").foregroundStyle(AXIsProcessTrusted() ? .green : .orange)
                    Text(AXIsProcessTrusted() ? "Accessibility is allowed" : "Accessibility is needed to read and fix text in other apps")
                    Spacer()
                    Button("Open Settings") {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                    }
                }
            }
        }.formStyle(.grouped)
    }
}
