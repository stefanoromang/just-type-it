// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum SidePanel: String, CaseIterable, Identifiable {
    case suggestions, tone, scores, generate, agents, integrity
    var id: String { rawValue }
    var label: String {
        switch self {
        case .suggestions: "Suggestions"
        case .tone: "Tone"
        case .scores: "Scores"
        case .generate: "AI Write"
        case .agents: "Agents"
        case .integrity: "Integrity"
        }
    }
    var icon: String {
        switch self {
        case .suggestions: "checkmark.bubble"
        case .tone: "face.smiling"
        case .scores: "chart.bar.xaxis"
        case .generate: "sparkles"
        case .agents: "person.2.wave.2"
        case .integrity: "doc.text.magnifyingglass"
        }
    }
}

struct MainView: View {
    private var ui: InterfaceLanguage { store.prefs.interfaceLanguage }
    @ObservedObject var model: EditorModel
    @ObservedObject var store: Store
    @ObservedObject private var theme = WritingTheme.shared
    private var appearance: WritingAppearance { theme.mode }
    @VState private var panel: SidePanel = .suggestions
    @VState private var showGoals = false
    @VState private var showSendCheck = false
    @VState private var search = ""
    @VState private var rewriteSource: (text: String, full: String, range: NSRange)?
    @VState private var showRewrite = false
    @VState private var wordTarget = false
    @VState private var showActivity = false
    @VState private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            sidebar.navigationSplitViewColumnWidth(min: 200, ideal: 230)
        } detail: {
            HSplitView {
                editor.frame(minWidth: 420)
                if !model.focusMode { rightPanel.frame(minWidth: 350, idealWidth: 390, maxWidth: 460) }
            }
        }
        .tint(appearance.actionText)
        .foregroundColor(appearance.ink)
        .background(appearance.canvas)
        .onChange(of: model.focusMode) { _, enabled in columnVisibility = enabled ? .detailOnly : .all }
        .onAppear {
            if model.docID == nil, let d = store.documents.sorted(by: { $0.modified > $1.modified }).first { model.load(d) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .newDocument)) { _ in newDoc() }
        .onReceive(NotificationCenter.default.publisher(for: .loadDocument)) { n in
            if let id = n.object as? UUID, let d = store.documents.first(where: { $0.id == id }) { model.load(d) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openDocument)) { _ in openFile() }
        .onReceive(NotificationCenter.default.publisher(for: .exportDocument)) { _ in exportFile() }
        .onReceive(NotificationCenter.default.publisher(for: .toggleFocusWriting)) { _ in model.focusMode.toggle() }
        .onChange(of: [store.prefs.correctnessOnly, store.prefs.aiChecks, store.prefs.checkPassive,
                       store.prefs.checkHedging, store.prefs.checkInclusive, store.prefs.checkConsistency]) { _, _ in model.recheck(immediate: true) }
        .onChange(of: store.prefs.languages) { _, _ in model.recheck(immediate: true) }
        .onChange(of: store.prefs.dialect) { _, _ in model.recheck(immediate: true) }
        .onChange(of: store.prefs.dictionary) { _, _ in model.recheck(immediate: true) }
        .sheet(isPresented: $showGoals) { GoalsSheet(model: model) }
        .alert("Writing activity / Actividad de escritura", isPresented: $showActivity) {
            Button("OK") {}
        } message: {
            Text("App-tool edits / Cambios con herramientas: \(model.activity.toolEdits)\nOther edits / Otros cambios: \(model.activity.otherEdits)\n\nCounts for this session only. They do not identify the author. / Solo se cuentan los cambios de esta sesión. No identifican al autor.")
        }
        .sheet(isPresented: $wordTarget) {
            VStack(alignment: .leading, spacing: 16) {
                Label("A little writing goal", systemImage: "target").font(.title3.bold())
                Text("Set 0 to turn the goal off. Your progress stays on this Mac.").foregroundStyle(.secondary)
                Stepper(value: $store.prefs.wordTarget, in: 0...100_000, step: 50) { Text("\(store.prefs.wordTarget) words") }
                HStack { Button("No target") { store.prefs.wordTarget = 0 }; Spacer(); Button("Done") { wordTarget = false }.keyboardShortcut(.defaultAction) }
            }.padding(24).frame(width: 380)
        }
        .sheet(isPresented: $showRewrite) {
            if let src = rewriteSource {
                RewritePanelView(original: src.text, aiAvailable: AIEngine.available, replace: { result in
                    if model.text == src.full { model.replace(src.range, with: result) }
                    else {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(result, forType: .string)
                        model.status = "The draft changed. The result is on your clipboard instead."
                    }
                    showRewrite = false
                }, copy: { result in
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(result, forType: .string)
                }, close: { showRewrite = false })
            }
        }
    }

    // MARK: Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                BrandMark(size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Just Type It").font(.headline).foregroundStyle(appearance.sidebarInk)
                    Text(ui.text("Your voice. A little brighter.")).font(.caption2).foregroundStyle(appearance.sidebarInk.opacity(0.8))
                }
                Spacer(minLength: 0)
            }.padding(16).background(appearance.panel)
            Divider()
            Button { newDoc() } label: {
                Label(ui.text("New document"), systemImage: "square.and.pencil").frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).tint(appearance.action).controlSize(.large).padding(12)
            List(selection: Binding(get: { model.docID }, set: { id in
                if let id, let d = store.documents.first(where: { $0.id == id }) { model.load(d) }
            })) {
                Section(ui.text("Documents")) {
                    ForEach(filteredDocs) { d in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(d.displayTitle).lineLimit(1)
                            Text("\(TextUtil.wordCount(d.text)) \(ui.text("words")) · \(d.modified.formatted(.relative(presentation: .named).locale(Locale(identifier: ui.rawValue))))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4).tag(d.id)
                        .contextMenu {
                            Button(ui.text("Duplicate")) { var c = d; c.id = UUID(); c.title = d.displayTitle + " copy"; store.documents.insert(c, at: 0) }
                            Button(ui.text("Delete"), role: .destructive) { delete(d) }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .searchable(text: $search, placement: .sidebar, prompt: Text(ui.text("Search documents")))
            Divider()
            HStack {
                Button { openFile() } label: { Label(ui.text("Open file…"), systemImage: "folder") }
                Spacer()
                SettingsLink { Image(systemName: "gearshape") }.accessibilityLabel(ui.text("Settings")).help(ui.text("Settings"))
            }
            .buttonStyle(.borderless).padding(12)
        }
        .background(appearance.canvas)
    }

    private var filteredDocs: [Document] {
        let docs = store.documents.sorted { $0.modified > $1.modified }
        guard !search.isEmpty else { return docs }
        return docs.filter { $0.displayTitle.localizedCaseInsensitiveContains(search) || $0.text.localizedCaseInsensitiveContains(search) }
    }

    // MARK: Editor

    private var editor: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                if model.focusMode {
                    Button { model.focusMode = false } label: { Image(systemName: "arrow.down.right.and.arrow.up.left") }.accessibilityLabel("Exit focus").help("Exit focus").keyboardShortcut(.escape, modifiers: [])
                }
                Button { showGoals = true } label: { Label(ui.text("Goals"), systemImage: "target") }
                    .help("Set intent, audience, formality and domain")
                Button {
                    let full = model.text
                    let selection = model.textView?.selectedRange() ?? NSRange(location: 0, length: 0)
                    let range = selection.length > 0 ? selection : NSRange(location: 0, length: (full as NSString).length)
                    rewriteSource = (TextUtil.substring(full, range), full, range)
                    showRewrite = true
                } label: { Label(ui.text("Rewrite"), systemImage: "wand.and.stars") }
                    .accessibilityLabel(ui.text("Rewrite or translate selected text"))
                    .help("Rewrite or translate selected text with your seven Quick Actions")
                    .disabled(model.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Spacer(minLength: 0)
                Menu {
                    Section(ui.text("Selection—or whole document")) {
                        ForEach(WritingTool.allCases) { tool in Button(ui.text(tool.label)) { model.applyWritingTool(tool) } }
                    }
                    Divider()
                    Button(ui.text(model.focusMode ? "Exit focus view" : "Focus writing view")) { model.focusMode.toggle() }
                    Button(ui.text("Word target…")) { wordTarget = true }
                    Button("Writing activity / Actividad de escritura…") { showActivity = true }
                    Menu(ui.text("Text size")) {
                        ForEach([12.0, 14, 16, 18, 20, 24, 28], id: \.self) { size in
                            Button("\(Int(size)) pt\(store.prefs.editorFontSize == size ? " ✓" : "")") { store.prefs.editorFontSize = size }
                        }
                    }
                    Button(ui.text("Export suggestion report…")) { exportReport() }
                } label: { Image(systemName: "ellipsis.circle") }.help("Offline text tools and editor options").accessibilityLabel("Writing tools")
                Button { exportFile() } label: { Image(systemName: "square.and.arrow.up") }.help("Export document").accessibilityLabel("Export document")
                Button { showSendCheck = true } label: { Image(systemName: "paperplane") }
                    .accessibilityLabel("Ready to send?")
                    .help("Final check before you send: mistakes, attachments, tone")
                    .popover(isPresented: $showSendCheck, arrowEdge: .bottom) {
                        SendCheckView(warnings: Proactive.preSendWarnings(model.text, issues: model.issues),
                                      fixAll: { model.acceptAll(); showSendCheck = false },
                                      copy: {
                                          NSPasteboard.general.clearContents()
                                          NSPasteboard.general.setString(model.text, forType: .string)
                                          showSendCheck = false
                                      })
                    }
            }.buttonStyle(.borderless)
            .padding(.horizontal, 24).frame(height: 48)
            .background(appearance.panel)
            Divider()
            TextField("Document title", text: Binding(get: {
                store.documents.first { $0.id == model.docID }?.title ?? ""
            }, set: { v in
                if let i = store.documents.firstIndex(where: { $0.id == model.docID }) { store.documents[i].title = v }
            }), prompt: Text(ui.text("Untitled document")))
            .textFieldStyle(.plain).font(.system(size: 28, weight: .semibold))
            .padding(.horizontal, 41).padding(.top, 36)
            TextEditorView(model: model)
            Divider()
            HStack(spacing: 12) {
                Text("\(model.metrics.words) \(ui.text("words"))").monospacedDigit()
                if store.prefs.wordTarget > 0 {
                    Button { wordTarget = true } label: {
                        HStack(spacing: 5) { ProgressView(value: WritingProgress.fraction(words: model.metrics.words, target: store.prefs.wordTarget)).frame(width: 28); Text("/ \(store.prefs.wordTarget)") }
                    }.buttonStyle(.plain).help("Change word target")
                }
                Menu {
                    Text("\(model.metrics.characters) characters")
                    Text("\(max(1, Int(model.metrics.readingTime.rounded(.up)))) min read")
                    Button("Word target…") { wordTarget = true }
                } label: { Image(systemName: "chart.bar") }.menuStyle(.borderlessButton).fixedSize().accessibilityLabel("Document statistics").help("Characters, reading time and word target")
                Spacer()
                LanguageMenu(store: store).menuStyle(.borderlessButton).lineLimit(1)
            }.font(.callout).padding(.horizontal, 16).frame(height: 36).background(appearance.panel)
            if !model.status.isEmpty || model.aiChecking || !AIEngine.available {
                HStack {
                    if !model.status.isEmpty {
                        Text(ui.text(model.status)).lineLimit(1).help(ui.text(model.status))
                        Button { model.status = "" } label: { Image(systemName: "xmark.circle") }.buttonStyle(.plain).accessibilityLabel("Dismiss status")
                    }
                    if model.aiChecking {
                        ProgressView().controlSize(.small)
                        Text(ui.text("AI is reviewing…"))
                    } else if !AIEngine.available {
                        Text(ui.text(AIEngine.unavailableReason)).lineLimit(1).help(ui.text(AIEngine.unavailableReason))
                    }
                }
                .font(.caption).foregroundStyle(.secondary).padding(.horizontal, 24).padding(.vertical, 8)
            }
        }
        .background(appearance.paper)
    }

    // MARK: Right panel

    private var rightPanel: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(ui.text("Writing assistant")).font(.headline).foregroundColor(appearance.isSR ? appearance.secondaryAccent : nil)
                Spacer()
                Picker(ui.text("Assistant panel"), selection: $panel) {
                    ForEach(SidePanel.allCases) { p in Label(ui.text(p.label), systemImage: p.icon).tag(p) }
                }.labelsHidden().fixedSize()
            }.padding(.horizontal, 16).frame(height: 48).background(appearance.panel)
            Divider()
            Group {
                switch panel {
                case .suggestions: SuggestionsPanel(model: model)
                case .tone: TonePanel(model: model)
                case .scores: ScoresPanel(model: model)
                case .generate: GeneratePanel(model: model)
                case .agents: AgentsPanel(model: model)
                case .integrity: IntegrityPanel(model: model)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .background(appearance.canvas)
    }

    // MARK: Files

    private func exportReport() {
        let panel = NSSavePanel(); panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        panel.nameFieldStringValue = "Writing suggestions.md"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try SuggestionTools.report(model.visibleIssues).write(to: url, atomically: true, encoding: .utf8); model.status = "Suggestion report saved." }
        catch { model.status = "Could not save report: \(error.localizedDescription)" }
    }

    private func newDoc() {
        let d = Document(title: "", text: "", goals: store.prefs.defaultGoals)
        store.documents.insert(d, at: 0)
        model.load(d)
    }

    private func delete(_ d: Document) {
        store.documents.removeAll { $0.id == d.id }
        if store.documents.isEmpty { store.documents = [Document(title: "", text: "")] }
        if model.docID == d.id, let first = store.documents.first { model.load(first) }
    }

    private func openFile() {
        let p = NSOpenPanel()
        p.allowedContentTypes = [.plainText, .rtf, .rtfd, .html, UTType(filenameExtension: "md") ?? .plainText,
                                 UTType(filenameExtension: "docx") ?? .data, UTType(filenameExtension: "odt") ?? .data, .data]
        p.allowsMultipleSelection = false
        guard p.runModal() == .OK, let url = p.url else { return }
        let text: String
        if let a = try? NSAttributedString(url: url, options: [:], documentAttributes: nil) {
            text = a.string
        } else {
            text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        }
        let d = Document(title: url.deletingPathExtension().lastPathComponent, text: text, goals: store.prefs.defaultGoals)
        store.documents.insert(d, at: 0)
        model.load(d)
    }

    private func exportFile() {
        let p = NSSavePanel()
        let title = store.documents.first { $0.id == model.docID }?.displayTitle ?? "Document"
        p.nameFieldStringValue = title
        p.allowedContentTypes = [.plainText, .rtf, UTType(filenameExtension: "docx") ?? .data, UTType(filenameExtension: "md") ?? .plainText]
        p.isExtensionHidden = false
        guard p.runModal() == .OK, let url = p.url else { return }
        let attr = NSAttributedString(string: model.text, attributes: [.font: NSFont.systemFont(ofSize: 12)])
        switch url.pathExtension.lowercased() {
        case "rtf":
            if let d = attr.rtf(from: NSRange(location: 0, length: attr.length), documentAttributes: [:]) { try? d.write(to: url) }
        case "docx":
            if let d = try? attr.data(from: NSRange(location: 0, length: attr.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.officeOpenXML]) { try? d.write(to: url) }
        default:
            try? model.text.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}

struct GoalsSheet: View {
    @ObservedObject var model: EditorModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Set goals").font(.title2.bold())
            Text("Get tailored suggestions based on your writing goals and audience.").foregroundStyle(.secondary)
            picker("Intent", selection: $model.goals.intent)
            picker("Audience", selection: $model.goals.audience)
            picker("Formality", selection: $model.goals.formality)
            picker("Domain", selection: $model.goals.domain)
            HStack {
                Button("Make these my defaults") { Store.shared.prefs.defaultGoals = model.goals }
                Spacer()
                Button("Done") { model.persist(); model.recheck(immediate: true); dismiss() }
                    .keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
            }
        }
        .padding(24).frame(width: 520)
    }

    private func picker<T: Hashable & Identifiable & CaseIterable>(_ title: String, selection: Binding<T>) -> some View where T.AllCases: RandomAccessCollection, T: RawRepresentable, T.RawValue == String {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            Picker(title, selection: selection) {
                ForEach(T.allCases) { v in Text(label(v)).tag(v) }
            }
            .pickerStyle(.segmented).labelsHidden()
        }
    }

    private func label<T>(_ v: T) -> String {
        switch v {
        case let x as Intent: x.label
        case let x as Audience: x.label
        case let x as Formality: x.label
        case let x as Domain: x.label
        default: "\(v)"
        }
    }
}

struct SendCheckView: View {
    let warnings: [Proactive.SendWarning]
    let fixAll: () -> Void
    let copy: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if warnings.isEmpty {
                Label("No pre-send warnings", systemImage: "checkmark.seal.fill").font(.headline).foregroundStyle(.green)
                Text("Review the wording, recipients and attachments before sending. These checks cannot verify attachments or guarantee accuracy.").font(.callout).foregroundStyle(.secondary)
            } else {
                Text("Before you send").font(.headline)
                ForEach(warnings, id: \.title) { w in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(w.title).font(.callout.weight(.semibold))
                            Text(w.detail).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            HStack {
                if warnings.contains(where: { $0.title.contains("correctness") }) { Button("Fix all", action: fixAll) }
                Spacer()
                Button("Copy text", action: copy).buttonStyle(.borderedProminent)
            }
        }
        .padding(16).frame(width: 340)
    }
}
