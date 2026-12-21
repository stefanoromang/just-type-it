// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import AppKit
import ApplicationServices
import SwiftUI

/// Checks the text box you're typing in, in any app, and draws underlines over it.
/// Uses the macOS Accessibility API to read the focused text field and the screen
/// position of each word; click an underline to see the fix.
@MainActor
final class Everywhere: ObservableObject {
    static let shared = Everywhere()

    @Published private(set) var running = false
    @Published private(set) var currentApp = ""
    @Published private(set) var issueCount = 0

    private var timer: Timer?
    private var element: AXUIElement?
    private var pid: pid_t = 0
    private var bundleID = ""
    private var lastText = ""
    private var textOffset = 0
    private var issues: [Issue] = []
    private var rects: [(Issue, [NSRect])] = []
    private var lastEdit = Date.distantPast
    private var checkedText: String?
    private var dismissed: Set<String> = []
    private var mouseMonitor: Any?
    private var keyMonitor: Any?
    private var activationObserver: NSObjectProtocol?
    private var enhancedPIDs: Set<pid_t> = []
    private var aiIssues: [Issue] = []
    private var aiTask: Task<Void, Never>?
    private var aiCheckedParagraphs: [String: [Issue]] = [:]
    private var lastAIRequest = ""
    private var checkSettings = ""
    private var layoutSignature = ""
    private var toneText = ""
    private var cachedTone: String?
    private func tone(_ text: String) -> String? {
        guard Store.shared.prefs.showTone else { return nil }
        if toneText != text { toneText = text; cachedTone = Proactive.toneEmoji(text)?.emoji }
        return cachedTone
    }
    @Published private(set) var aiWorking = false
    @Published private(set) var fieldStatus = "Waiting for an editable text field"
    @Published var pausedUntil: Date?
    @Published private(set) var editError: String?
    private var applyingCorrection = false
    private let summary = CardPanel()

    private let overlay = OverlayWindow()
    private let badge = BadgePanel()
    private let card = CardPanel()

    static let defaultExcluded: Set<String> = [
        "com.apple.Terminal", "com.googlecode.iterm2", "com.microsoft.VSCode", "com.apple.dt.Xcode", "dev.warp.Warp-Stable",
        "com.mitchellh.ghostty", "com.todesktop.230313mzl4w4u92", "dev.zed.Zed", "com.apple.keychainaccess",
        "com.1password.1password", "com.agilebits.onepassword7", "com.bitwarden.desktop", "ai.opencode.desktop",
    ]

    var isTrusted: Bool { AXIsProcessTrusted() }

    func start() {
        guard !running else { return }
        if !AXIsProcessTrusted() {
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(opts)
        }
        running = true
        scheduleTick(0.3)
        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown]) { _ in
            MainActor.assumeIsolated {
                let s = Everywhere.shared
                if s.timer?.fireDate.timeIntervalSinceNow ?? 0 > 0.3 { s.scheduleTick(0.15) }
            }
        }
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { Everywhere.shared.scheduleTick(0.1) }
        }
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp]) { e in
            let p = NSEvent.mouseLocation
            MainActor.assumeIsolated { Everywhere.shared.clicked(at: p) }
            _ = e
        }
    }

    /// Polls quickly while you type and slows down when nothing changes, to save battery.
    private func scheduleTick(_ interval: TimeInterval) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { _ in
            MainActor.assumeIsolated {
                let s = Everywhere.shared
                guard s.running else { return }
                s.tick()
                let idle = Date().timeIntervalSince(s.lastEdit)
                s.scheduleTick(idle < 5 ? 0.25 : (idle < 60 ? 0.5 : 1.0))
            }
        }
        timer?.tolerance = interval * 0.2
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        pendingAutocorrect?.cancel()
        aiTask?.cancel()
        if let o = activationObserver { NSWorkspace.shared.notificationCenter.removeObserver(o) }
        activationObserver = nil
        if let m = mouseMonitor { NSEvent.removeMonitor(m) }
        if let m = keyMonitor { NSEvent.removeMonitor(m) }
        mouseMonitor = nil
        keyMonitor = nil
        running = false
        hideAll()
    }

    private func hideAll() {
        overlay.orderOut(nil)
        badge.orderOut(nil)
        card.orderOut(nil)
        summary.orderOut(nil)
        rects = []
        issueCount = 0
        layoutSignature = ""
    }

    // MARK: Polling

    private func tick() {
        guard !applyingCorrection else { return }
        guard AXIsProcessTrusted() else { fieldStatus = "Accessibility permission is needed"; hideAll(); return }
        if let until = pausedUntil {
            if Date() < until { hideAll(); return }
            pausedUntil = nil
        }
        guard let app = NSWorkspace.shared.frontmostApplication else { hideAll(); return }
        let bid = app.bundleIdentifier ?? ""
        if bid == Bundle.main.bundleIdentifier {
            // Our own suggestion card is interactive; keep it, hide the rest.
            if !card.isVisible { overlay.orderOut(nil); badge.orderOut(nil) }
            return
        }
        let prefs = Store.shared.prefs
        let settings = "\(prefs.languages)|\(prefs.dialect)|\(prefs.dictionary)|\(prefs.aiEverywhere)|\(prefs.checkPassive)|\(prefs.checkHedging)|\(prefs.checkInclusive)|\(prefs.defaultGoals)|\(prefs.brandTone)|\(prefs.styleRules)|\(prefs.correctnessOnly)"
        if settings != checkSettings {
            checkSettings = settings
            checkedText = nil
            lastAIRequest = ""
            aiCheckedParagraphs.removeAll()
            aiIssues = []
            aiTask?.cancel()
        }
        if Everywhere.defaultExcluded.contains(bid) || prefs.excludedApps.contains(bid) { fieldStatus = "Checking is excluded or paused in this app"; hideAll(); currentApp = app.localizedName ?? ""; return }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        if !enhancedPIDs.contains(app.processIdentifier) {
            // Chromium and Electron apps (Chrome, Edge, Slack, Teams, Notion…) only expose web text when asked.
            AXUIElementSetAttributeValue(axApp, "AXManualAccessibility" as CFString, kCFBooleanTrue)
            if ["com.google.Chrome", "com.microsoft.edgemac", "com.brave.Browser", "company.thebrowser.Browser", "com.vivaldi.Vivaldi", "com.operasoftware.Opera", FocusedEditor.outlookID].contains(bid) {
                AXUIElementSetAttributeValue(axApp, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)
            }
            enhancedPIDs.insert(app.processIdentifier)
        }
        AXUIElementSetMessagingTimeout(axApp, 0.25)
        currentApp = app.localizedName ?? ""
        guard let el = FocusedEditor.resolve(app: axApp, pid: app.processIdentifier, bundleID: bid) else { fieldStatus = "This field is protected or does not expose editable text"; hideAll(); element = nil; return }
        fieldStatus = "Watching the focused text field"
        if element == nil || !CFEqual(el, element!) || pid != app.processIdentifier {
            hideAll()
            element = el
            pid = app.processIdentifier
            bundleID = bid
            lastText = ""
            checkedText = nil
            issues = []
            aiIssues = []
            autocorrected = []
            aiTask?.cancel()
            lastAIRequest = ""
            card.orderOut(nil)
        }
        guard let full = string(el, kAXValueAttribute) else { fieldStatus = "This editor does not expose its text"; hideAll(); return }
        if full != lastText {
            let grew = (full as NSString).length > (lastText as NSString).length
            lastText = full
            lastEdit = Date()
            card.orderOut(nil)
            if grew, Store.shared.prefs.autocorrect { autocorrectRecent(full, in: el) }
        }
        // Check after a short pause in typing; AI looks at the current paragraph after a longer pause.
        if checkedText != full, Date().timeIntervalSince(lastEdit) > 0.20 {
            runCheck(full, element: el)
            scheduleAI(full, element: el)
        }
        layout(el)
    }

    private func string(_ el: AXUIElement, _ attr: String) -> String? {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &v) == .success else { return nil }
        return v as? String
    }

    private func selectedRange(_ el: AXUIElement) -> NSRange? {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, kAXSelectedTextRangeAttribute as CFString, &v) == .success, let v,
              CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        var r = CFRange()
        guard AXValueGetValue(v as! AXValue, .cfRange, &r) else { return nil }
        return NSRange(location: r.location, length: r.length)
    }

    // MARK: Checking

    private func runCheck(_ full: String, element el: AXUIElement) {
        checkedText = full
        let ns = full as NSString
        guard ns.length > 0, TextUtil.wordCount(full) >= 2 else { issues = []; return }
        // Long documents: check the region around the cursor.
        var offset = 0
        var text = full
        let window = 6000
        if ns.length > window * 2 {
            let caret = min(max(0, selectedRange(el)?.location ?? 0), ns.length)
            var start = max(0, caret - window)
            var end = min(ns.length, caret + window)
            let before = ns.substring(to: start)
            if let p = before.range(of: "\n", options: .backwards) { start = (before as NSString).length - (String(before[p.upperBound...]) as NSString).length }
            let tail = ns.substring(from: end)
            if let p = tail.range(of: "\n") { end += (String(tail[..<p.lowerBound]) as NSString).length }
            offset = start
            text = ns.substring(with: NSRange(location: start, length: end - start))
        }
        var opts = CheckOptions.from(Store.shared.prefs, goals: goalsForApp())
        opts.consistency = false
        let found = RuleEngine.check(text, options: opts)
            .filter { !dismissed.contains(key($0)) }
            .filter { $0.kind != "Engagement/Repetition" && $0.kind != "Style/Clarity/LongSentence" }
            .map { i -> Issue in var i = i; i.range.location += offset; return i }
        // Don't flag the word being typed right now.
        let caret = selectedRange(el)?.location ?? -1
        var merged = found.filter { i in
            !(NSMaxRange(i.range) == caret && i.kind.hasPrefix("Spelling") && caret == ns.length)
        }
        // Keep AI suggestions that still match the text and don't overlap rule suggestions.
        aiIssues = aiIssues.filter { TextUtil.substring(full, $0.range) == $0.original && !dismissed.contains(key($0)) }
        for a in aiIssues where !merged.contains(where: { NSIntersectionRange($0.range, a.range).length > 0 }) { merged.append(a) }
        issues = merged.filter { !Store.shared.prefs.correctnessOnly || $0.group == .correctness }.sorted { $0.range.location < $1.range.location }
        textOffset = offset
        layoutSignature = ""
    }

    /// Runs Apple Intelligence on the paragraph around the cursor (and caches each paragraph's result).
    private func scheduleAI(_ full: String, element el: AXUIElement) {
        guard full != lastAIRequest else { return }
        aiTask?.cancel()
        guard Store.shared.prefs.aiEverywhere, AIEngine.available, TextUtil.wordCount(full) >= 4 else { return }
        lastAIRequest = full
        let caret = selectedRange(el)?.location ?? (full as NSString).length
        aiTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard let self, !Task.isCancelled, self.lastText == full else { return }
            let paras = TextUtil.paragraphs(full)
            // Paragraph at the cursor first, then the rest of what's visible (up to 4 paragraphs).
            let ordered = paras.sorted { abs($0.range.location - caret) < abs($1.range.location - caret) }.prefix(4)
            self.aiWorking = true
            defer { self.aiWorking = false }
            var found: [Issue] = []
            for p in ordered where TextUtil.wordCount(p.text) >= 4 {
                if Task.isCancelled || self.lastText != full { return }
                let local: [Issue]
                if let cached = self.aiCheckedParagraphs[p.text] {
                    local = cached
                } else {
                    let rules = self.issues.filter { $0.source != .ai }.compactMap { i -> Issue? in
                        guard NSLocationInRange(i.range.location, p.range) else { return nil }
                        var j = i; j.range.location -= p.range.location; return j
                    }
                    local = await AIEngine.deepCheck(p.text, goals: self.goalsForApp(), dialect: Store.shared.prefs.dialect, brand: Store.shared.prefs.brandTone, existing: rules)
                    if Task.isCancelled { return }
                    self.aiCheckedParagraphs[p.text] = local
                    if self.aiCheckedParagraphs.count > 300 { self.aiCheckedParagraphs.removeAll() }
                }
                found += local.map { var i = $0; i.range.location += p.range.location; return i }
            }
            guard !Task.isCancelled, self.running, self.lastText == full, let current = self.element, CFEqual(current, el) else { return }
            self.aiIssues = found
            self.runCheck(full, element: el)
        }
    }

    static let emailApps: Set<String> = ["com.microsoft.Outlook", "com.apple.mail", "com.readdle.smartemail-Mac", "com.superhuman.electron"]

    private func goalsForApp() -> Goals {
        var g = Store.shared.prefs.defaultGoals
        let chat = ["com.tinyspeck.slackmacgap", "com.microsoft.teams2", "com.apple.MobileSMS", "net.whatsapp.WhatsApp", "com.hnc.Discord"]
        if Self.emailApps.contains(bundleID) { g.domain = .email; g.formality = .neutral }
        if chat.contains(bundleID) { g.domain = .casual; g.formality = .informal }
        if bundleID == "com.microsoft.Word" || bundleID == "com.apple.iWork.Pages" { g.domain = .general }
        return g
    }

    private func key(_ i: Issue) -> String { "\(i.kind)|\(i.original.lowercased())" }

    // MARK: Drawing

    private func layout(_ el: AXUIElement) {
        guard !issues.isEmpty, lastText == checkedText else {
            overlay.orderOut(nil)
            issueCount = issues.count
            // A clean text box gets a small green check, so you can see Just Type It is watching.
            if issues.isEmpty, lastText == checkedText, TextUtil.wordCount(lastText) >= 3, let frame = elementFrame(el) {
                badge.show(count: 0, worst: .correctness, tone: tone(lastText), near: frame)
            } else if issues.isEmpty { badge.orderOut(nil) }
            return
        }
        guard let frame = elementFrame(el) else { hideAll(); return }
        // Skip re-measuring when nothing moved (saves CPU; Accessibility calls are slow).
        let probe = issues.first.flatMap { bounds(el, $0.range) } ?? .zero
        let sig = "\(frame)|\(probe)|\(issues.count)|\(lastText.count)"
        if sig == layoutSignature, overlay.isVisible || rects.isEmpty { return }
        layoutSignature = sig
        let visible = frame.insetBy(dx: -2, dy: -2)
        var out: [(Issue, [NSRect])] = []
        let ns = lastText as NSString
        let caret = selectedRange(el)?.location ?? 0
        let nearby = issues.sorted { abs($0.range.location - caret) < abs($1.range.location - caret) }.prefix(80)
        for i in nearby where NSMaxRange(i.range) <= ns.length {
            guard TextUtil.substring(lastText, i.range) == i.original else { continue }
            let rs = lineRects(el, i.range).filter { visible.intersects($0) && $0.width > 0 && $0.height > 0 && $0.height < 80 }
            if !rs.isEmpty { out.append((i, rs)) }
        }
        rects = out
        issueCount = issues.count
        if out.isEmpty { overlay.orderOut(nil) } else { overlay.show(frame: frame, marks: out.map { ($0.0.group.nsColor, $0.1, $0.0.range.length > 40) }) }
        badge.show(count: issues.count, worst: issues.contains { $0.group == .correctness } ? IssueGroup.correctness : (issues.first?.group ?? .clarity),
                   tone: tone(lastText), near: frame)
    }

    /// Reads typed AXValues safely; nil if the app returns anything else.
    private static func checked(_ ref: CFTypeRef?, _ type: AXValueType) -> AXValue? {
        guard let ref, CFGetTypeID(ref) == AXValueGetTypeID() else { return nil }
        let v = ref as! AXValue
        return AXValueGetType(v) == type ? v : nil
    }
    static func axPoint(_ ref: CFTypeRef?) -> CGPoint? {
        guard let v = checked(ref, .cgPoint) else { return nil }
        var p = CGPoint.zero; return AXValueGetValue(v, .cgPoint, &p) ? p : nil
    }
    static func axSize(_ ref: CFTypeRef?) -> CGSize? {
        guard let v = checked(ref, .cgSize) else { return nil }
        var s = CGSize.zero; return AXValueGetValue(v, .cgSize, &s) ? s : nil
    }
    static func axRect(_ ref: CFTypeRef?) -> CGRect? {
        guard let v = checked(ref, .cgRect) else { return nil }
        var r = CGRect.zero; return AXValueGetValue(v, .cgRect, &r) ? r : nil
    }

    private func frame(of el: AXUIElement) -> CGRect? {
        guard let pt = Everywhere.axPoint(FocusedEditor.attribute(el, kAXPositionAttribute)),
              let sz = Everywhere.axSize(FocusedEditor.attribute(el, kAXSizeAttribute)) else { return nil }
        return CGRect(origin: pt, size: sz)
    }

    private func elementFrame(_ el: AXUIElement) -> NSRect? {
        guard let f = frame(of: el) else { return nil }
        let pt = f.origin, sz = f.size
        guard sz.width > 10, sz.height > 8 else { return nil }
        var r = toCocoa(CGRect(origin: pt, size: sz))
        // Web and Office editors report the whole scrollable page; clip to the visible window.
        if let w = windowFrame(el) { r = r.intersection(w) }
        if let screen = NSScreen.screens.first(where: { $0.frame.intersects(r) }) { r = r.intersection(screen.visibleFrame) }
        return r.isEmpty ? nil : r
    }

    private func windowFrame(_ el: AXUIElement) -> NSRect? {
        guard let win = FocusedEditor.element(el, kAXWindowAttribute), let f = frame(of: win) else { return nil }
        return toCocoa(f)
    }

    /// One rect per line for a range (handles wrapped phrases).
    private func lineRects(_ el: AXUIElement, _ range: NSRange) -> [NSRect] {
        guard let whole = bounds(el, range) else { return [] }
        if whole.height < 30 || range.length < 3 { return [whole] }
        // Spans multiple lines: measure each word.
        var out: [NSRect] = []
        let text = TextUtil.substring(lastText, range)
        for w in TextUtil.words(text) {
            if let r = bounds(el, NSRange(location: range.location + w.range.location, length: w.range.length)) {
                if let last = out.last, abs(last.minY - r.minY) < 3 { out[out.count - 1] = last.union(r) } else { out.append(r) }
            }
        }
        return out
    }

    private func bounds(_ el: AXUIElement, _ range: NSRange) -> NSRect? {
        guard let rect = FocusedEditor.bounds(el, range: range) else { return nil }
        return toCocoa(rect)
    }

    /// Accessibility uses top-left origin; AppKit uses bottom-left of the primary screen.
    private func toCocoa(_ r: CGRect) -> NSRect {
        let h = NSScreen.screens.first?.frame.height ?? 0
        return NSRect(x: r.minX, y: h - r.maxY, width: r.width, height: r.height)
    }

    // MARK: Interaction

    private func clicked(at p: NSPoint) {
        if card.isVisible, card.frame.contains(p) { return }
        if summary.isVisible, summary.frame.contains(p) { return }
        summary.orderOut(nil)
        if badge.isVisible, badge.frame.contains(p) { return }
        guard let hit = rects.first(where: { $0.1.contains { $0.insetBy(dx: -2, dy: -4).contains(p) } }) else {
            card.orderOut(nil)
            return
        }
        showCard(hit.0, below: hit.1.first!)
    }

    func showAllFromBadge() {
        card.orderOut(nil)
        if summary.isVisible { summary.orderOut(nil); return }
        let view = EverywhereSummary(issues: issues, text: lastText, app: currentApp, aiWorking: aiWorking,
                                     apply: { [weak self] i in self?.apply(i, i.replacements.first ?? ""); self?.refreshSummary() },
                                     show: { [weak self] i in
                                         guard let self else { return }
                                         self.summary.orderOut(nil)
                                         let anchor = self.rects.first { $0.0.id == i.id }?.1.first ?? self.badge.frame
                                         self.showCard(i, below: anchor)
                                     },
                                     fixAll: { [weak self] in self?.fixAll() },
                                     openInApp: { [weak self] in self?.summary.orderOut(nil); self?.openInApp() },
                                     close: { [weak self] in self?.summary.orderOut(nil) })
        summary.showAbove(view, anchor: badge.frame)
    }

    private func refreshSummary() {
        guard summary.isVisible else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self, self.summary.isVisible else { return }
            self.summary.orderOut(nil)
            if !self.issues.isEmpty { self.showAllFromBadge() }
        }
    }

    /// Applies every suggestion that has a fix, from the end of the text backwards so positions stay valid.
    private func fixAll() {
        summary.orderOut(nil)
        let list = issues.filter { !$0.replacements.isEmpty && $0.range.length <= 80 }.sorted { $0.range.location > $1.range.location }
        Task { @MainActor in
            var lastStart = Int.max
            for i in list where NSMaxRange(i.range) <= lastStart {
                guard await self.applyCorrection(i, i.replacements.first ?? "") else { break }
                lastStart = i.range.location
            }
        }
    }

    private func showCard(_ issue: Issue, below anchor: NSRect) {
        let idx = issues.firstIndex { $0.id == issue.id } ?? 0
        let view = EverywhereCard(issue: issue, index: idx, total: issues.count,
                                  apply: { [weak self] rep in self?.apply(issue, rep) },
                                  dismiss: { [weak self] in self?.dismiss(issue) },
                                  addWord: { [weak self] in Store.shared.addToDictionary(issue.original); self?.recheckNow() },
                                  next: { [weak self] in self?.step(from: issue, by: 1) },
                                  previous: { [weak self] in self?.step(from: issue, by: -1) },
                                  openInApp: { [weak self] in self?.openInApp() })
        card.show(view, below: anchor)
    }

    private func step(from issue: Issue, by d: Int) {
        guard let i = issues.firstIndex(where: { $0.id == issue.id }), !issues.isEmpty else { return }
        let n = issues[(i + d + issues.count) % issues.count]
        let anchor = rects.first { $0.0.id == n.id }?.1.first ?? card.frame.offsetBy(dx: 0, dy: card.frame.height)
        showCard(n, below: anchor)
    }

    private func recheckNow() {
        checkedText = nil
        card.orderOut(nil)
    }

    private func dismiss(_ issue: Issue) {
        dismissed.insert(key(issue))
        issues.removeAll { $0.id == issue.id }
        Store.shared.stats.suggestionsDismissed += 1
        card.orderOut(nil)
        if let el = element { layout(el) }
    }

    private func openInApp() {
        card.orderOut(nil)
        let d = Document(title: "From \(currentApp)", text: lastText, goals: goalsForApp())
        Store.shared.documents.insert(d, at: 0)
        NotificationCenter.default.post(name: .loadDocument, object: d.id)
        AppDelegate.openMain()
    }

    /// Replaces the flagged text inside the other app.
    private func apply(_ issue: Issue, _ replacement: String) {
        Task { @MainActor in _ = await applyCorrection(issue, replacement) }
    }

    @Published private(set) var lastAutocorrect: Proactive.Correction?

    private var autocorrected: Set<String> = []
    private func attemptKey(_ f: Proactive.Correction) -> String { "\(f.range.location)|\(f.original)" }

    /// Fixes obvious typos in the words just finished before the cursor (fast typists can finish
    /// several words between two checks). Undo with ⌘Z.
    private func autocorrectRecent(_ full: String, in el: AXUIElement) {
        guard !applyingCorrection, let caret = selectedRange(el)?.location else { return }
        let ns = full as NSString
        let dict = Set(Store.shared.prefs.dictionary.map { $0.lowercased() })
        // The typo list is English: only autocorrect while writing English.
        let recent = ns.substring(with: NSRange(location: max(0, min(caret, ns.length) - 300), length: min(caret, ns.length) - max(0, min(caret, ns.length) - 300)))
        guard Language.detect(recent, among: Store.shared.prefs.languages) == "en" else { return }
        // Look at word boundaries in the last 60 characters before the caret, nearest last.
        let from = max(0, caret - 60)
        var fixes: [Proactive.Correction] = []
        for i in stride(from: caret, to: from, by: -1) where i <= ns.length {
            guard let f = Proactive.autocorrect(full, caret: i, dictionary: dict), !autocorrected.contains(attemptKey(f)) else { continue }
            if !fixes.contains(where: { $0.range.location == f.range.location }) { fixes.append(f) }
        }
        guard !fixes.isEmpty else { return }
        pendingAutocorrect?.cancel()
        // Wait for a short pause in typing so a correction never lands in the middle of a keystroke.
        pendingAutocorrect = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard let self, !Task.isCancelled, !self.applyingCorrection, self.lastText == full, self.string(el, kAXValueAttribute) == full,
                  self.selectedRange(el)?.location == caret else { return }
            // Apply every finished typo from the end backwards so earlier offsets stay valid.
            var snapshot = full
            var caretNow = caret
            for fix in fixes.sorted(by: { $0.range.location > $1.range.location }) {
                guard await self.applyAutocorrect(fix, in: el, snapshot: snapshot, caret: caretNow) else { break }
                snapshot = self.string(el, kAXValueAttribute) ?? snapshot
                caretNow += (fix.replacement as NSString).length - fix.range.length
            }
        }
    }

    private var pendingAutocorrect: Task<Void, Never>?

    private func applyAutocorrect(_ fix: Proactive.Correction, in el: AXUIElement, snapshot: String, caret: Int) async -> Bool {
        applyingCorrection = true
        defer { applyingCorrection = false }
        let ok = await AccessibilityEdit.apply(editor: el, appPID: pid, bundleID: bundleID, snapshot: snapshot,
                                                range: fix.range, original: fix.original, replacement: fix.replacement, automatic: true)
        // Remember failures too (by position and word) so a field that can't be edited isn't retried forever;
        // a different word typed at the same spot still gets corrected.
        autocorrected.insert(attemptKey(fix))
        guard ok else { return false }
        let delta = (fix.replacement as NSString).length - fix.range.length
        var cf = CFRange(location: caret + delta, length: 0)
        if let v = AXValueCreate(.cfRange, &cf) { AXUIElementSetAttributeValue(el, kAXSelectedTextRangeAttribute as CFString, v) }
        lastAutocorrect = fix
        Store.shared.stats.autocorrections += 1
        lastText = string(el, kAXValueAttribute) ?? lastText
        lastEdit = Date()
        checkedText = nil
        return true
    }

    private func applyCorrection(_ issue: Issue, _ replacement: String) async -> Bool {
        guard !applyingCorrection else { return false }
        card.orderOut(nil)
        guard let el = element, let current = string(el, kAXValueAttribute),
              TextUtil.substring(current, issue.range) == issue.original else { recheckNow(); return false }
        var rep = replacement
        var range = issue.range
        if rep.isEmpty {
            let ns = current as NSString
            if NSMaxRange(range) < ns.length, ns.substring(with: NSRange(location: NSMaxRange(range), length: 1)) == " ", !issue.original.hasSuffix(" ") {
                range.length += 1
            }
            let start = range.location == 0 || ".!?\n".contains(ns.substring(with: NSRange(location: max(0, range.location - 2), length: min(2, range.location))).last(where: { $0 != " " }) ?? ".")
            if start, NSMaxRange(range) < ns.length {
                let next = ns.substring(with: NSRange(location: NSMaxRange(range), length: 1))
                range.length += 1
                rep = next.uppercased()
            }
        }
        applyingCorrection = true
        defer { applyingCorrection = false }
        let done = await AccessibilityEdit.apply(editor: el, appPID: pid, bundleID: bundleID,
                                                 snapshot: current, range: range,
                                                 original: TextUtil.substring(current, range), replacement: rep)
        checkedText = nil
        lastEdit = Date().addingTimeInterval(-1)
        guard done else {
            editError = "Couldn't safely apply the correction. Click back into your draft and try again."
            return false
        }
        editError = nil
        Store.shared.recordAccept(issue)
        issues.removeAll { $0.id == issue.id }
        return true
    }
}

extension Notification.Name {
    static let loadDocument = Notification.Name("jti.loadDocument")
}

// MARK: Windows

/// Transparent, click-through window that draws the underlines.
final class OverlayWindow: NSWindow {
    private let canvas = UnderlineView()

    init() {
        super.init(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .ignoresCycle]
        isReleasedWhenClosed = false
        contentView = canvas
    }

    func show(frame: NSRect, marks: [(NSColor, [NSRect], Bool)]) {
        if self.frame != frame { setFrame(frame, display: false) }
        canvas.marks = marks.map { m in (m.0, m.1.map { NSRect(x: $0.minX - frame.minX, y: $0.minY - frame.minY, width: $0.width, height: $0.height) }, m.2) }
        canvas.needsDisplay = true
        if !isVisible || !isOnActiveSpace || !occlusionState.contains(.visible) { orderFrontRegardless() }
    }
}

final class UnderlineView: NSView {
    var marks: [(NSColor, [NSRect], Bool)] = []

    override func draw(_ dirtyRect: NSRect) {
        for (color, rects, dotted) in marks {
            for r in rects {
                let y = r.minY + 0.5
                let p = NSBezierPath()
                p.lineWidth = dotted ? 1.5 : 2.2
                p.lineCapStyle = .round
                if dotted { p.setLineDash([2, 3], count: 2, phase: 0) }
                p.move(to: NSPoint(x: r.minX, y: y))
                p.line(to: NSPoint(x: r.maxX, y: y))
                color.withAlphaComponent(0.9).setStroke()
                p.stroke()
                if !dotted {
                    color.withAlphaComponent(0.08).setFill()
                    NSBezierPath(roundedRect: r.insetBy(dx: -1, dy: 0), xRadius: 2, yRadius: 2).fill()
                }
            }
        }
    }
}

/// Panels that don't take focus away from the app you're typing in.
class FloatingPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .ignoresCycle]
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
    }
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class FirstMouseHostingView<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class BadgePanel: FloatingPanel {
    private var count = -1
    private var group: IssueGroup = .correctness

    private var tone: String?

    func show(count: Int, worst: IssueGroup, tone: String? = nil, near frame: NSRect) {
        let size: CGFloat = 26
        let width: CGFloat = tone == nil ? size : size * 2 + 2
        var origin = NSPoint(x: frame.maxX - width - 6, y: frame.minY + 6)
        let area: (NSScreen) -> CGFloat = { screen in
            let intersection = screen.visibleFrame.intersection(frame)
            return intersection.isNull ? 0 : intersection.width * intersection.height
        }
        if let screen = NSScreen.screens.max(by: { area($0) < area($1) }) {
            let visible = screen.visibleFrame
            origin.x = min(max(origin.x, visible.minX + 6), visible.maxX - width - 6)
            origin.y = min(max(origin.y, visible.minY + 6), visible.maxY - size - 6)
        }
        if count != self.count || worst != group || tone != self.tone {
            self.count = count
            group = worst
            self.tone = tone
            let v = FirstMouseHostingView(rootView: BadgeView(count: count, color: worst.color, tone: tone) {
                MainActor.assumeIsolated { Everywhere.shared.showAllFromBadge() }
            })
            v.frame = NSRect(x: 0, y: 0, width: width, height: size)
            contentView = v
        }
        let f = NSRect(origin: origin, size: NSSize(width: width, height: size))
        if self.frame != f { setFrame(f, display: true) }
        if !isVisible || !isOnActiveSpace || !occlusionState.contains(.visible) { orderFrontRegardless() }
    }
}

struct BadgeView: View {
    let count: Int
    let color: Color
    var tone: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 2) {
                if let tone {
                    ZStack { Circle().fill(.regularMaterial); Text(tone).font(.system(size: 13)) }
                        .help("Your tone")
                }
                ZStack {
                    Circle().fill(count == 0 ? Color.green : color)
                    if count == 0 { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white) }
                    else { Text(count > 99 ? "99+" : "\(count)").font(.system(size: count > 9 ? 10 : 12, weight: .bold)).foregroundStyle(.white) }
                }
            }
        }
        .buttonStyle(.plain)
        .help("Just Type It: \(count) suggestion\(count == 1 ? "" : "s")")
    }
}

final class CardPanel: FloatingPanel {
    func showAbove<V: View>(_ view: V, anchor: NSRect) {
        let host = FirstMouseHostingView(rootView: AnyView(view.frame(width: 360)))
        let size = host.fittingSize
        host.frame = NSRect(origin: .zero, size: size)
        contentView = host
        var origin = NSPoint(x: anchor.maxX - size.width, y: anchor.maxY + 8)
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(anchor.origin) }) ?? NSScreen.main {
            let vf = screen.visibleFrame
            if origin.y + size.height > vf.maxY { origin.y = anchor.minY - size.height - 8 }
            origin.x = min(max(vf.minX + 4, origin.x), vf.maxX - size.width - 4)
            origin.y = max(vf.minY + 4, origin.y)
        }
        setFrame(NSRect(origin: origin, size: size), display: true)
        orderFrontRegardless()
    }

    func show<V: View>(_ view: V, below anchor: NSRect) {
        let host = FirstMouseHostingView(rootView: AnyView(view.frame(width: 330)))
        let size = host.fittingSize
        host.frame = NSRect(origin: .zero, size: size)
        contentView = host
        var origin = NSPoint(x: anchor.minX - 10, y: anchor.minY - size.height - 6)
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(anchor.origin) }) ?? NSScreen.main {
            let vf = screen.visibleFrame
            if origin.y < vf.minY { origin.y = anchor.maxY + 6 }
            origin.x = min(max(vf.minX + 4, origin.x), vf.maxX - size.width - 4)
        }
        setFrame(NSRect(origin: origin, size: size), display: true)
        orderFrontRegardless()
    }
}

struct EverywhereCard: View {
    let issue: Issue
    let index: Int
    let total: Int
    let apply: (String) -> Void
    let dismiss: () -> Void
    let addWord: () -> Void
    let next: () -> Void
    let previous: () -> Void
    let openInApp: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Circle().fill(issue.group.color).frame(width: 8, height: 8)
                Text(issue.group.label.uppercased()).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                if issue.source == .ai { Label("AI", systemImage: "sparkles").font(.caption2).foregroundStyle(.purple) }
                Text("·").foregroundStyle(.secondary)
                Text(issue.title).font(.caption.weight(.semibold))
                Spacer()
                if total > 1 {
                    Button(action: previous) { Image(systemName: "chevron.left") }.buttonStyle(.borderless)
                    Text("\(index + 1)/\(total)").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    Button(action: next) { Image(systemName: "chevron.right") }.buttonStyle(.borderless)
                }
            }
            if issue.range.length <= 80 {
                Text(issue.original).strikethrough(!issue.replacements.isEmpty).foregroundStyle(.secondary).lineLimit(3)
            }
            if !issue.replacements.isEmpty {
                FlowButtons(options: issue.replacements, color: issue.group.color, action: apply)
            }
            Text(issue.explanation).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack(spacing: 14) {
                Button(action: dismiss) { Label("Dismiss", systemImage: "xmark") }
                if issue.kind.hasPrefix("Spelling") {
                    Button(action: addWord) { Label("Add to dictionary", systemImage: "book") }
                }
                Spacer()
                Button(action: openInApp) { Image(systemName: "arrow.up.forward.app") }.help("Open in Just Type It for tone, rewrites and AI tools")
            }
            .buttonStyle(.borderless).font(.caption).foregroundStyle(.secondary)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12).fill(.regularMaterial))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.1)))
        .padding(1)
    }
}

struct EverywhereSummary: View {
    let issues: [Issue]
    var text: String = ""
    let app: String
    let aiWorking: Bool
    let apply: (Issue) -> Void
    let show: (Issue) -> Void
    let fixAll: () -> Void
    let openInApp: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "character.cursor.ibeam").foregroundStyle(.tint)
                Text("Just Type It").font(.headline)
                Text("· \(app)").foregroundStyle(.secondary).lineLimit(1)
                Spacer()
                if aiWorking { ProgressView().controlSize(.mini); Text("AI").font(.caption2).foregroundStyle(.secondary) }
                Button(action: close) { Image(systemName: "xmark") }.buttonStyle(.borderless)
            }
            HStack(spacing: 6) {
                ForEach(IssueGroup.allCases) { g in
                    let n = issues.filter { $0.group == g }.count
                    VStack(spacing: 0) {
                        Text("\(n)").font(.system(size: 13, weight: .bold)).monospacedDigit()
                        Text(g.label).font(.system(size: 9))
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(g.color.opacity(n > 0 ? 0.15 : 0.04)))
                    .foregroundStyle(n > 0 ? g.color : .secondary)
                }
            }
            let warnings = Store.shared.prefs.preSendCheck ? Proactive.preSendWarnings(text, issues: issues).filter { !$0.title.contains("correctness") } : []
            if !warnings.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(warnings, id: \.title) { w in
                        Label { Text("\(Text(w.title).bold()) · \(w.detail)").font(.caption) } icon: {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        }
                    }
                }
                .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.1)))
            }
            if issues.isEmpty {
                Label("No mistakes found", systemImage: "checkmark.seal.fill").foregroundStyle(.green).padding(.vertical, 6)
            }
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(issues.prefix(60)) { i in
                        HStack(alignment: .top, spacing: 8) {
                            Circle().fill(i.group.color).frame(width: 7, height: 7).padding(.top, 5)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(i.original.prefix(40)).strikethrough(!i.replacements.isEmpty).foregroundStyle(.secondary).lineLimit(1)
                                    if let r = i.replacements.first {
                                        Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.secondary)
                                        Text(r.isEmpty ? "remove" : r).bold().lineLimit(1)
                                    }
                                }.font(.callout)
                                Text(i.title + (i.source == .ai ? " ✨" : "")).font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if !i.replacements.isEmpty {
                                Button("Fix") { apply(i) }.controlSize(.small)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { show(i) }
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Color.primary.opacity(0.04)))
                    }
                }
            }
            .frame(maxHeight: 300)
            HStack {
                Button(action: openInApp) { Label("Open in editor", systemImage: "arrow.up.forward.app") }.buttonStyle(.borderless).font(.caption)
                Spacer()
                let fixable = issues.filter { !$0.replacements.isEmpty }.count
                Button("Fix all (\(fixable))", action: fixAll).buttonStyle(.borderedProminent).disabled(fixable == 0)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(.regularMaterial))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.primary.opacity(0.1)))
        .padding(1)
    }
}
