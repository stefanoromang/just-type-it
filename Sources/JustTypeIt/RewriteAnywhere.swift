// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import AppKit
import ApplicationServices
import Carbon.HIToolbox
import SwiftUI

/// Rewrite styles offered for highlighted text, in any app.
enum RewriteMode: String, Codable, CaseIterable, Identifiable {
    case improve, professional, casual, shorter, longer, enthusiastic, friendly, confident, clearer, simpler,
         formal, diplomatic, persuasive, grammarOnly, bullets, summarize, reply, spanish, english,
         empathetic, direct, subject, actions, followUp, decline, executive, agenda,
         welcome, thanks, support, explain, social, bilingual
    var id: String { rawValue }

    var label: String {
        switch self {
        case .improve: "Improve it"
        case .professional: "More professional"
        case .casual: "More casual"
        case .shorter: "Shorter"
        case .longer: "Longer"
        case .enthusiastic: "More enthusiastic"
        case .friendly: "Friendlier"
        case .confident: "More confident"
        case .clearer: "Clearer"
        case .simpler: "Simpler"
        case .formal: "More formal"
        case .diplomatic: "More diplomatic"
        case .persuasive: "More persuasive"
        case .grammarOnly: "Fix grammar only"
        case .bullets: "Bullet points"
        case .summarize: "Summarize"
        case .reply: "Write a reply"
        case .spanish: "Translate to Spanish"
        case .english: "Translate to English"
        case .empathetic: "More empathetic"
        case .direct: "More direct"
        case .subject: "Email subject"
        case .actions: "Extract action items"
        case .followUp: "Write a follow-up"
        case .decline: "Politely decline"
        case .executive: "Executive summary"
        case .agenda: "Meeting agenda"
        case .welcome: "Welcome message"
        case .thanks: "Thank-you message"
        case .support: "Customer-support reply"
        case .explain: "Explain a correction"
        case .social: "Social post"
        case .bilingual: "English + Spanish"
        }
    }

    var icon: String {
        switch self {
        case .improve: "wand.and.stars"
        case .professional: "briefcase"
        case .casual: "cup.and.saucer"
        case .shorter: "arrow.down.right.and.arrow.up.left"
        case .longer: "arrow.up.left.and.arrow.down.right"
        case .enthusiastic: "party.popper"
        case .friendly: "face.smiling"
        case .confident: "bolt"
        case .clearer: "eye"
        case .simpler: "textformat.size.smaller"
        case .formal: "building.columns"
        case .diplomatic: "hand.raised"
        case .persuasive: "megaphone"
        case .grammarOnly: "checkmark.circle"
        case .bullets: "list.bullet"
        case .summarize: "text.alignleft"
        case .reply: "arrowshape.turn.up.left"
        case .spanish, .english: "character.bubble"
        case .empathetic: "heart"
        case .direct: "arrow.right"
        case .subject: "envelope"
        case .actions: "checklist"
        case .followUp: "arrow.uturn.forward"
        case .decline: "hand.raised.slash"
        case .executive: "doc.text"
        case .agenda: "calendar"
        case .welcome: "hand.wave"
        case .thanks: "heart.text.square"
        case .support: "bubble.left.and.bubble.right"
        case .explain: "lightbulb"
        case .social: "text.bubble"
        case .bilingual: "character.bubble"
        }
    }

    static let primary: [RewriteMode] = [.professional, .enthusiastic, .casual, .shorter, .grammarOnly, .spanish, .english]

    static func normalized(_ modes: [RewriteMode]) -> [RewriteMode] {
        Array((modes + primary).prefix(7))
    }

    var isTranslation: Bool { self == .spanish || self == .english }
    var languageInstruction: String {
        switch self {
        case .spanish: "Write ONLY in Spanish. Translate from English when needed; do not translate into English."
        case .english: "Write ONLY in English. Translate from Spanish when needed; do not translate into Spanish."
        case .bilingual: "Output English first under English:, then Spanish under Español:. Both versions must communicate the same meaning."
        default: "Keep the original language. Do not translate."
        }
    }

    var instruction: String {
        switch self {
        case .improve: "Improve the text: fix every error and make it clearer, smoother and more engaging, keeping the meaning and the author's voice."
        case .professional: "Rewrite the text so it sounds professional and polished, suitable for work."
        case .casual: "Rewrite the text in a relaxed, casual, conversational tone."
        case .shorter: "Rewrite the text much shorter and more concise, keeping every key point."
        case .longer: "Rewrite the text so it is about twice as long: use complete, well-punctuated sentences, explain the reason a little more and add a polite closing. Do not invent names, dates or numbers."
        case .enthusiastic: "Rewrite the text so it sounds warm, upbeat and enthusiastic."
        case .friendly: "Rewrite the text so it sounds warm, kind and friendly."
        case .confident: "Rewrite the text so it sounds confident and assertive: remove hedging like 'I think', 'maybe', 'just'."
        case .clearer: "Rewrite the text so it is as clear and easy to follow as possible."
        case .simpler: "Rewrite the text in simple, plain language that anyone can understand."
        case .formal: "Rewrite the text in a formal register."
        case .diplomatic: "Rewrite the text so it is tactful and diplomatic, softening anything that could sound blunt."
        case .persuasive: "Rewrite the text so it is more persuasive and compelling."
        case .grammarOnly: "Correct every spelling, grammar, capitalization and punctuation mistake (for example 'alot' → 'a lot', 'cant' → 'can't', 'i' → 'I', 'u' → 'you'). Keep the same words otherwise."
        case .bullets: "Turn the text into a short list of clear bullet points starting with '- '."
        case .summarize: "Summarize the text in one to three sentences."
        case .reply: "The text is a message the user received. Write a helpful, polite reply in the user's voice (first person). Never use placeholders like [Name]."
        case .spanish: "Translate the text into natural Spanish, preserving meaning, tone, names, numbers, dates, URLs and paragraph breaks. If already Spanish, return it unchanged."
        case .english: "Translate the text into natural English, preserving meaning, tone, names, numbers, dates, URLs and paragraph breaks. If already English, return it unchanged."
        case .empathetic: "Rewrite with empathy and understanding. Briefly acknowledge a concern only if the original states one; otherwise use warm courteous wording. Preserve the meaning and facts. Do not invent apologies, promises, feelings or commitments."
        case .direct: "Make the request direct, clear and concise while remaining courteous. Write complete natural sentences, not labels such as Request for. Prefer Please when making a request. Preserve the meaning; do not turn uncertainty into a promise."
        case .subject: "Write one concise email subject line based only on this text. Output a single line without a Subject: prefix or quotes. Do not invent deadlines or urgency."
        case .actions: "Extract the action items explicitly stated in this text as bullet points. Do not invent owners, dates or tasks. Keep proposals labelled as proposed, never confirmed. If no actions are stated, say no explicit action items were found."
        case .followUp: "Write a short courteous follow-up using only the facts in this text. Do not claim prior contact unless the text states it. Do not invent deadlines, promises or placeholders."
        case .decline: "Write a brief polite decline responding to this text. Thank the sender for the invitation or offer, then courteously decline. Do not invent a reason, alternative commitment or excuse. Preserve supplied facts."
        case .executive: "Summarize this text for a busy decision-maker in at most three sentences. Lead with the decision or main point; include only stated facts. Do not add inferred risks, decisions, reasons or next steps. Keep proposals as proposals, not confirmed decisions."
        case .agenda: "Turn the supplied topics into a concise meeting agenda using bullet points. Do not invent attendees, durations, decisions, dates or topics."
        case .welcome: "Write a short warm welcome message from the supplied context. Address the person by the exact name supplied, if a name is present. Preserve supplied names. Do not invent names, benefits, offers or promises."
        case .thanks: "Write a genuine concise thank-you message using only the supplied context. Address the person by the exact name supplied, if a name is present. Preserve supplied names. Do not invent gifts, achievements or future commitments."
        case .support: "Draft a helpful customer-support response to the supplied message. Acknowledge the issue and ask for missing essential information if needed. Do not invent company policies, refunds, delivery dates or promises."
        case .explain: "Explain the grammar or wording correction suggested by the supplied text in plain language. If the text is already correct, say so; do not invent a rule or error. Give one brief example."
        case .social: "Turn the supplied text into one concise social post. Preserve its factual claims. Do not invent statistics, endorsements, hashtags, promotions or urgency."
        case .bilingual: "Write two versions of the supplied message: natural English and natural Spanish. Preserve meaning, tone, names, dates and numbers. Do not add commentary beyond the two language labels."
        }
    }

    /// Modes that also work without Apple Intelligence (rule-based).
    var worksOffline: Bool { self == .grammarOnly || self == .shorter || self == .confident }
}

/// Produces rewrites: Apple Intelligence when available, rules otherwise.
@MainActor
enum Rewriter {
    static func versions(of text: String, mode: RewriteMode, custom: String? = nil, count: Int = 3, varied: Bool = false) async -> [String] {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, count > 0, text.utf16.count <= 6000 else { return [] }
        let protect = mode.isTranslation || mode == .bilingual || Store.shared.prefs.preserveDetails
        let instruction = (custom.map { "Rewrite the text following this instruction: \($0)" } ?? mode.instruction) + "\n" + mode.languageInstruction
        var out: [String] = []
        if AIEngine.available {
            let goals = Store.shared.prefs.defaultGoals
            let brand = Store.shared.prefs.brandTone
            // First version: deterministic. Others: varied wording.
            if let a = await AIEngine.transform(text, instruction, goals: goals, brand: brand, preserveLanguage: false,
                                              temperature: varied && !mode.isTranslation && mode != .grammarOnly ? 0.7 : 0) { out.append(clean(a)) }
            if count > 1 && mode != .grammarOnly && mode != .summarize && !mode.isTranslation {
                let ins = instruction + "\nDo not invent facts. Output ONLY the resulting text, with no commentary or quotes."
                for _ in 1..<count {
                    if Task.isCancelled { return [] }
                    if let b = await AIEngine.run(ins, "TEXT:\n<<<\n\(text)\n>>>", temperature: 0.8) {
                        let v = clean(b)
                        if !out.contains(v) && v != text { out.append(v) }
                    }
                }
            }
        }
        // The model sometimes returns the text unchanged; ask once more, more firmly.
        let unchanged: (String) -> Bool = { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        out.removeAll(where: unchanged)
        if out.isEmpty, AIEngine.available, !mode.isTranslation, mode != .grammarOnly, !Task.isCancelled {
            let firm = instruction + "\nThe output MUST be different from the input. Output ONLY the rewritten text."
            if let c = await AIEngine.run(firm, "TEXT:\n<<<\n\(text)\n>>>", temperature: 0.5).map(clean), !unchanged(c) { out.append(c) }
        }
        // Grammar fixes: make sure the rule engine's corrections are applied too.
        if mode == .grammarOnly || mode == .improve || mode == .professional || mode == .formal {
            out = out.map { v in offline(v, mode: .grammarOnly) ?? v }
        }
        if Task.isCancelled { return [] }
        if out.isEmpty, custom == nil, mode.worksOffline, let rule = offline(text, mode: mode) { out.append(rule) }
        return out.map { mode == .subject ? SuggestionTools.subjectLine($0) : $0 }
            .filter { !$0.isEmpty && (!protect || (mode == .bilingual ? bilingualPreservesDetails(text, $0) : translationPreservesDetails(text, $0))) }
    }

    /// A translation must not silently change an amount, order number, date, URL or email address.
    static func translationPreservesDetails(_ source: String, _ result: String) -> Bool {
        let details: (String) -> [String] = { text in
            TextUtil.matches("https?://[^\\s<>]+|[\\w.+-]+@[\\w.-]+\\.[A-Za-z]{2,}|\\b(?=[A-Za-z0-9_-]*[0-9])(?=[A-Za-z0-9_-]*[A-Za-z])[A-Za-z0-9_-]+\\b|[0-9]+(?:[.,/:-][0-9]+)*", in: text)
                .map { TextUtil.substring(text, $0.range) }
        }
        return details(source) == details(result)
    }

    static func bilingualPreservesDetails(_ source: String, _ result: String) -> Bool {
        guard let split = result.range(of: "Español:"), let english = result.range(of: "English:"), english.upperBound <= split.lowerBound else { return false }
        return translationPreservesDetails(source, String(result[english.upperBound..<split.lowerBound]))
            && translationPreservesDetails(source, String(result[split.upperBound...]))
    }

    static func clean(_ s: String) -> String {
        AIEngine.removePlaceholdersForReplies(s).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Rule-based fallback: applies every grammar fix, and for some modes, the matching style fixes.
    static func offline(_ text: String, mode: RewriteMode) -> String? {
        guard mode.worksOffline else { return nil }
        var o = CheckOptions.from(Store.shared.prefs, goals: Store.shared.prefs.defaultGoals)
        o.consistency = false
        let issues = RuleEngine.check(text, options: o).filter { i in
            guard !i.replacements.isEmpty, i.range.length <= 80 else { return false }
            switch mode {
            case .grammarOnly: return i.group == .correctness
            case .shorter: return i.group == .correctness || i.kind.hasPrefix("Style/Wordiness")
            case .confident: return i.group == .correctness || i.kind == "Style/Confidence/Hedging"
            default: return i.group == .correctness || i.group == .clarity
            }
        }.sorted { $0.range.location > $1.range.location }
        var result = text as NSString
        var lastStart = Int.max
        for i in issues where NSMaxRange(i.range) <= lastStart {
            result = result.replacingCharacters(in: i.range, with: i.replacements[0]) as NSString
            lastStart = i.range.location
        }
        let s = TextBrainLite.capitalizeSentences(result as String)
        return s == text ? nil : s
    }
}

enum TextBrainLite {
    static func capitalizeSentences(_ s: String) -> String {
        var out = ""
        var capNext = true
        for ch in s {
            if capNext, ch.isLetter { out.append(contentsOf: ch.uppercased()); capNext = false; continue }
            out.append(ch)
            if ".!?\n".contains(ch) { capNext = true } else if !ch.isWhitespace { capNext = false }
        }
        return out
    }
}

/// ⌃⌥R in any app: rewrite the highlighted text. A small floating button also appears next to
/// a selection of a few words, so it's one click.
@MainActor
final class RewriteAnywhere {
    static let shared = RewriteAnywhere()
    private var panel: NSPanel?
    private var source: (app: NSRunningApplication, element: AXUIElement?, range: NSRange?, text: String, snapshot: String?)?
    private var hotKeyRef: EventHotKeyRef?
    private let button = SelectionButton()
    private var timer: Timer?
    private var lastSelection = ""

    func install() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if id.id == 2 { RewriteAnywhere.shared.run() } else { QuickCheck.shared.run() }
                }
            }
            return noErr
        }, 1, &spec, nil, nil)
        let id = EventHotKeyID(signature: OSType(0x4A54_4954), id: 2)
        RegisterEventHotKey(UInt32(kVK_ANSI_R), UInt32(controlKey | optionKey), id, GetApplicationEventTarget(), 0, &hotKeyRef)
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            MainActor.assumeIsolated { RewriteAnywhere.shared.watchSelection() }
        }
    }

    // MARK: Floating button next to a selection

    private func watchSelection() {
        let prefs = Store.shared.prefs
        guard prefs.checkEverywhere, (Everywhere.shared.pausedUntil ?? .distantPast) <= Date(),
              AXIsProcessTrusted(), panel?.isVisible != true, let app = NSWorkspace.shared.frontmostApplication,
              let bundle = app.bundleIdentifier, bundle != Bundle.main.bundleIdentifier,
              !Everywhere.defaultExcluded.contains(bundle), !prefs.excludedApps.contains(bundle) else { button.orderOut(nil); return }
        let reply = prefs.offerEmailReply && Everywhere.emailApps.contains(bundle)
        guard prefs.rewriteButton || reply else { button.orderOut(nil); return }
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(ax, 0.2)
        guard let el = FocusedEditor.resolve(app: ax, pid: app.processIdentifier, bundleID: app.bundleIdentifier ?? ""),
              let range = AccessibilityEdit.selection(el), range.length > 0,
              let full = FocusedEditor.string(el, kAXValueAttribute),
              let sel = Range(range, in: full).map({ String(full[$0]) }), TextUtil.wordCount(sel) >= 3 else {
            button.orderOut(nil); lastSelection = ""; return
        }
        guard let rect = selectionRect(el, range) else { button.orderOut(nil); return }
        if sel != lastSelection { lastSelection = sel }
        button.show(near: rect, reply: reply) { [weak self] in self?.run() }
    }

    private func selectionRect(_ el: AXUIElement, _ range: NSRange) -> NSRect? {
        guard let r = FocusedEditor.bounds(el, range: NSRange(location: range.location, length: min(range.length, 2000))) else { return nil }
        let h = NSScreen.screens.first?.frame.height ?? 0
        return NSRect(x: r.minX, y: h - r.maxY, width: r.width, height: r.height)
    }

    // MARK: Rewrite panel

    func run() {
        button.orderOut(nil)
        guard let app = NSWorkspace.shared.frontmostApplication, app.bundleIdentifier != Bundle.main.bundleIdentifier else { return }
        Task {
            for _ in 0..<30 {
                if CGEventSource.flagsState(.combinedSessionState).intersection([.maskControl, .maskAlternate, .maskCommand, .maskShift]).isEmpty { break }
                try? await Task.sleep(nanoseconds: 20_000_000)
            }
            guard NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier else { return }
            // Prefer reading the selection directly (keeps the clipboard untouched); fall back to ⌘C.
            let ax = AXUIElementCreateApplication(app.processIdentifier)
            var element: AXUIElement?
            var range: NSRange?
            var text: String?
            var snapshot: String?
            if AXIsProcessTrusted(), let el = FocusedEditor.resolve(app: ax, pid: app.processIdentifier, bundleID: app.bundleIdentifier ?? ""),
               let r = AccessibilityEdit.selection(el), r.length > 0, let full = FocusedEditor.string(el, kAXValueAttribute),
               let rr = Range(r, in: full) {
                element = el; range = r; text = String(full[rr])
                snapshot = full
            }
            if text == nil { text = await QuickCheck.shared.copySelectionPublic() }
            guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                QuickCheck.shared.show(text: "", canReplace: false, note: "Highlight some text in any app, then press ⌃⌥R to rewrite it.")
                return
            }
            source = (app, element, range, text, snapshot)
            show(text, emailReply: Store.shared.prefs.offerEmailReply && Everywhere.emailApps.contains(app.bundleIdentifier ?? ""))
        }
    }

    private func show(_ text: String, emailReply: Bool) {
        panel?.close()
        let view = RewritePanelView(original: text, aiAvailable: AIEngine.available,
                                    replace: { [weak self] new in self?.replace(with: new) },
                                    copy: { new in
                                        NSPasteboard.general.clearContents()
                                        NSPasteboard.general.setString(new, forType: .string)
                                    },
                                    close: { [weak self] in self?.panel?.close() }, offerEmailReply: emailReply)
        let p = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 600, height: 560),
                        styleMask: [.titled, .closable, .resizable, .fullSizeContentView, .utilityWindow], backing: .buffered, defer: false)
        p.title = "Just Type It – Rewrite"
        p.isFloatingPanel = true
        p.level = .floating
        p.contentView = NSHostingView(rootView: view)
        p.isReleasedWhenClosed = false
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main {
            let m = NSEvent.mouseLocation
            let x = min(max(screen.visibleFrame.minX + 10, m.x - 300), screen.visibleFrame.maxX - 610)
            let y = min(max(screen.visibleFrame.minY + 10, m.y - 580), screen.visibleFrame.maxY - 570)
            p.setFrameOrigin(NSPoint(x: x, y: y))
        } else { p.center() }
        NSApp.activate(ignoringOtherApps: true)
        p.makeKeyAndOrderFront(nil)
        panel = p
    }

    /// Puts the rewrite back into the original app, replacing exactly the highlighted text.
    private func replace(with new: String) {
        panel?.close()
        guard let src = source else { return }
        src.app.activate()
        Task { @MainActor in
            guard await QuickCheck.waitUntilFrontmost(src.app) else {
                copyWithNotice(new, "Couldn't switch back to \(src.app.localizedName ?? "the app"). The rewrite is on your clipboard; press ⌘V to paste it.")
                return
            }
            if let el = src.element, let range = src.range, let full = FocusedEditor.string(el, kAXValueAttribute),
               full == src.snapshot, TextUtil.substring(full, range) == src.text {
                if await AccessibilityEdit.apply(editor: el, appPID: src.app.processIdentifier, bundleID: src.app.bundleIdentifier ?? "",
                                                 snapshot: full, range: range, original: src.text, replacement: new) {
                    Store.shared.stats.rewrites += 1
                    return
                }
                // Only fall back to pasting if nothing changed and the same text is still selected.
                guard FocusedEditor.string(el, kAXValueAttribute) == full, AccessibilityEdit.selection(el) == range else {
                    copyWithNotice(new, "The text changed before the rewrite could be applied. The rewrite is on your clipboard; press ⌘V to paste it.")
                    return
                }
            }
            copyWithNotice(new, "The original selection could not be verified. The rewrite is on your clipboard; select where it belongs and press ⌘V.")
        }
    }
}

/// Puts text on the clipboard and tells the user, when it can't be placed safely.
@MainActor func copyWithNotice(_ text: String, _ message: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
    let alert = NSAlert()
    alert.messageText = "Just Type It"
    alert.informativeText = message
    NSApp.activate(ignoringOtherApps: true)
    alert.runModal()
}

/// Small round button that floats next to selected text.
final class SelectionButton: FloatingPanel {
    private var action: (() -> Void)?
    private var showingReply: Bool?

    func show(near rect: NSRect, reply: Bool, action: @escaping () -> Void) {
        self.action = action
        if contentView == nil || showingReply != reply {
            showingReply = reply
            let v = FirstMouseHostingView(rootView: SelectionButtonView(reply: reply) { [weak self] in self?.action?() })
            v.frame = NSRect(x: 0, y: 0, width: 30, height: 30)
            contentView = v
        }
        var origin = NSPoint(x: rect.maxX + 4, y: rect.maxY - 4)
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(rect.origin) }) ?? NSScreen.main {
            origin.x = min(origin.x, screen.visibleFrame.maxX - 34)
            origin.y = min(max(origin.y, screen.visibleFrame.minY + 4), screen.visibleFrame.maxY - 34)
        }
        let f = NSRect(origin: origin, size: NSSize(width: 30, height: 30))
        if frame != f { setFrame(f, display: true) }
        if !isVisible { orderFrontRegardless() }
    }
}

struct SelectionButtonView: View {
    @ObservedObject private var theme = WritingTheme.shared
    private var appearance: WritingAppearance { theme.mode }
    let reply: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(LinearGradient(colors: appearance.isSR ? [appearance.action, appearance.action] : [Color(red: 0.09, green: 0.72, blue: 0.53), Color(red: 0.05, green: 0.47, blue: 0.62)], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: reply ? "arrowshape.turn.up.left" : "wand.and.stars").font(.system(size: 13, weight: .semibold)).foregroundStyle(appearance == .srDark ? Color.black : .white)
            }
            .shadow(radius: 2)
        }
        .buttonStyle(.plain)
        .help(reply ? "Open reply and rewrite options" : "Rewrite with Just Type It (⌃⌥R)")
    }
}

struct RewritePanelView: View {
    @ObservedObject private var theme = WritingTheme.shared
    private var appearance: WritingAppearance { theme.mode }
    private var ui: InterfaceLanguage { store.prefs.interfaceLanguage }
    let original: String
    let aiAvailable: Bool
    let replace: (String) -> Void
    let copy: (String) -> Void
    let close: () -> Void
    var offerEmailReply = false

    @VState private var mode: RewriteMode?
    @VState private var versions: [String] = []
    @VState private var selected = 0
    @VState private var working = false
    @VState private var custom = ""
    @VState private var showMore = false
    @VState private var edited = ""
    @VState private var copied = false
    @ObservedObject private var store = Store.shared
    @VState private var configuring = false
    @VState private var rewriteTask: Task<Void, Never>?
    @VState private var lastCustom: String?
    @VState private var showOriginal = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                BrandMark(size: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text(ui.text("Rewrite your selection")).font(.title3.weight(.semibold)).foregroundColor(appearance.isSR ? appearance.secondaryAccent : nil)
                    Text(ui.text("Choose a tone, shorten, or translate. You stay in control.")).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(ui.text("Customize…")) { configuring = true }.disabled(working)
            }
            Divider()
            DisclosureGroup(isExpanded: $showOriginal) {
                ScrollView { Text(original).font(.callout).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
                    .frame(maxHeight: 90).padding(.top, 6)
            } label: { Text("Original · \(TextUtil.wordCount(original)) words").font(.caption.weight(.medium)).foregroundStyle(.secondary) }
            ScrollView {
            if offerEmailReply {
                Button(ui.text("Draft a reply to this selection")) { go(.reply) }
                    .buttonStyle(BrandActionStyle(selected: mode == .reply))
                    .disabled(working || !aiAvailable)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 6) {
                ForEach(Array((showMore ? RewriteMode.allCases : RewriteMode.normalized(store.prefs.quickActions)).enumerated()), id: \.offset) { _, m in
                    Button { go(m) } label: {
                        Label(ui.text(m.label), systemImage: m.icon).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(BrandActionStyle(selected: mode == m))
                    .disabled(working || (!aiAvailable && !m.worksOffline))
                }
            }
            }.frame(height: showMore ? 220 : 138)
            HStack {
                Button(ui.text(showMore ? "Fewer styles" : "More styles…")) { showMore.toggle() }.buttonStyle(.link)
                Spacer()
                if !aiAvailable { Text("Turn on Apple Intelligence for every style").font(.caption).foregroundStyle(.orange) }
            }
            Toggle(ui.text("Protect numbers, links and email addresses"), isOn: $store.prefs.preserveDetails)
                .font(.caption).disabled(working)
            HStack {
                TextField(ui.text("Describe your own rewrite"), text: $custom)
                    .textFieldStyle(.roundedBorder).onSubmit { if !custom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { go(.improve, custom: custom) } }
                    .accessibilityLabel(ui.text("Custom rewrite instruction"))
                Button(ui.text("Rewrite")) { go(.improve, custom: custom) }.disabled(custom.isEmpty || working || !aiAvailable)
            }
            Divider()
            if working {
                HStack { ProgressView().controlSize(.small); Text(ui.text("Writing on your Mac…")).foregroundStyle(.secondary) }
                Button(ui.text("Cancel generation")) { rewriteTask?.cancel(); working = false; mode = nil }
            } else if !versions.isEmpty {
                HStack { Text(ui.text("Suggested version")).font(.headline); Spacer(); Text(ui.text("Editable preview")).font(.caption).foregroundStyle(.secondary) }
                if versions.count > 1 {
                    Picker("", selection: $selected) {
                        ForEach(versions.indices, id: \.self) { Text("Version \($0 + 1)").tag($0) }
                    }
                    .pickerStyle(.segmented).labelsHidden()
                    .onChange(of: selected) { _, v in edited = versions[v] }
                }
                TextEditor(text: $edited).font(.callout).frame(minHeight: 100, maxHeight: 180)
                    .accessibilityLabel("Editable rewrite preview")
                    .scrollContentBackground(.hidden).padding(8).background(appearance.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(appearance.edge))
                DisclosureGroup(ui.text("See changes")) {
                    ScrollView { DiffText(old: original, new: edited).frame(maxWidth: .infinity, alignment: .leading) }.frame(maxHeight: 80)
                }.font(.caption)
                HStack {
                    Text("\(TextUtil.wordCount(original)) → \(TextUtil.wordCount(edited)) words").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button(ui.text("Try again")) { if let mode { go(mode, custom: lastCustom, varied: true) } }
                    Button(ui.text(copied ? "Copied" : "Copy")) { copy(edited); copied = true }
                    Button(ui.text("Replace")) { replace(edited) }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        .disabled(edited.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            } else if mode != nil {
                Text(mode?.isTranslation == true || store.prefs.preserveDetails ? "No protected result was returned. The model may be unavailable, the text may already be correct, or numeric details / links changed. Try a shorter selection." : "No alternative was returned. The text may already be correct, or the local model could not complete the request.").foregroundStyle(.secondary)
            } else {
                Text("Choose an action. Preview and edit the result before replacing your selection. ‘Try again’ generates another version.").font(.callout).foregroundStyle(.secondary)
            }
            if original.utf16.count > 6000 { Text("Select at most 6,000 characters for a rewrite or translation.").foregroundStyle(.orange) }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(appearance.canvas).foregroundColor(appearance.ink)
        .tint(appearance.actionText)
        .frame(minWidth: 560, minHeight: 480)
        .onExitCommand(perform: close)
        .onDisappear { rewriteTask?.cancel() }
        .onChange(of: edited) { _, _ in copied = false }
        .sheet(isPresented: $configuring) { QuickActionsSettings(store: store) }
    }

    private func go(_ m: RewriteMode, custom: String? = nil, varied: Bool = false) {
        guard !working, original.utf16.count <= 6000, aiAvailable || (m.worksOffline && custom == nil) else { return }
        mode = m
        lastCustom = custom
        working = true
        versions = []
        copied = false
        rewriteTask = Task {
            let v = await Rewriter.versions(of: original, mode: m, custom: custom?.isEmpty == false ? custom : nil, count: 1, varied: varied)
            guard !Task.isCancelled else { return }
            versions = v
            selected = 0
            edited = v.first ?? ""
            working = false
        }
    }
}

struct QuickActionsSettings: View {
    private var ui: InterfaceLanguage { store.prefs.interfaceLanguage }
    @ObservedObject var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(ui.text("Your seven Quick Actions")).font(.headline)
            Text("Choose what each button does. Changes are saved on this Mac.").foregroundStyle(.secondary)
            ForEach(0..<7, id: \.self) { slot in
                Picker("Action \(slot + 1)", selection: Binding(get: {
                    RewriteMode.normalized(store.prefs.quickActions)[slot]
                }, set: { value in
                    var actions = RewriteMode.normalized(store.prefs.quickActions)
                    actions[slot] = value
                    store.prefs.quickActions = actions
                })) {
                    ForEach(RewriteMode.allCases) { Text(ui.text($0.label)).tag($0) }
                }
            }
            HStack {
                Button(ui.text("Restore defaults")) { store.prefs.quickActions = RewriteMode.primary }
                Spacer()
                Button(ui.text("Done")) { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }.padding(24).frame(width: 440)
    }
}

/// Shows a rewrite with removed words struck through and added words highlighted.
struct DiffText: View {
    let old: String
    let new: String
    var body: some View {
        Text(attributed)
            .font(.callout)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var attributed: AttributedString {
        let a = old.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
        let b = new.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
        guard a.count * b.count < 200_000 else { return AttributedString(new) }
        var lcs = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in stride(from: a.count - 1, through: 0, by: -1) {
            for j in stride(from: b.count - 1, through: 0, by: -1) {
                lcs[i][j] = a[i] == b[j] ? lcs[i + 1][j + 1] + 1 : max(lcs[i + 1][j], lcs[i][j + 1])
            }
        }
        var out = AttributedString()
        var i = 0, j = 0
        func add(_ s: String, _ kind: Int) {
            var piece = AttributedString(s + " ")
            if kind < 0 { piece.strikethroughStyle = .single; piece.foregroundColor = .secondary }
            if kind > 0 { piece.backgroundColor = Color.green.opacity(0.25) }
            out += piece
        }
        while i < a.count || j < b.count {
            if i < a.count, j < b.count, a[i] == b[j] { add(b[j], 0); i += 1; j += 1 }
            else if j < b.count, i == a.count || lcs[i][j + 1] >= lcs[i + 1][j] { add(b[j], 1); j += 1 }
            else { add(a[i], -1); i += 1 }
        }
        return out
    }
}
