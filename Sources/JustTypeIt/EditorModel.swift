// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import AppKit
import SwiftUI

/// State for the open document: text, live suggestions, scores.
@MainActor
final class EditorModel: ObservableObject {
    @Published var text: String = ""
    @Published private(set) var activity = WritingActivity()
    @Published var issues: [Issue] = []
    @Published var metrics = Metrics()
    @Published var selectedIssueID: UUID?
    @Published var filter: IssueGroup?
    @Published var aiChecking = false
    @Published var docID: UUID?
    @Published var goals = Goals()
    @Published var status: String = ""
    @Published var suggestionQuery = ""
    @Published var priorityOrder = false
    @Published var aiOnly = false
    @Published var focusMode = false
    var correctnessFocus: Bool {
        get { store.prefs.correctnessOnly }
        set { store.prefs.correctnessOnly = newValue; recheck(immediate: true) }
    }

    weak var textView: NSTextView?
    let store: Store
    init(store: Store? = nil) { self.store = store ?? Store.shared }
    private var checkTask: Task<Void, Never>?
    private var aiTask: Task<Void, Never>?
    private var ignored: Set<String> = []
    private var aiIssues: [Issue] = []
    private var lastAIText = ""
    private var revision = UUID()
    private var activeAIRequest = UUID()

    var visibleIssues: [Issue] {
        SuggestionTools.visible(issues, group: filter, query: suggestionQuery, priority: priorityOrder, aiOnly: aiOnly)
    }

    func load(_ doc: Document) {
        revision = UUID(); activeAIRequest = UUID(); aiChecking = false
        aiTask?.cancel(); checkTask?.cancel(); metricsTask?.cancel()
        store.saveNow()
        docID = doc.id
        activity = WritingActivity()
        text = doc.text
        goals = doc.goals
        ignored = doc.ignoredKeys
        aiIssues = []
        lastAIText = ""
        selectedIssueID = nil
        suggestionQuery = ""; aiOnly = false
        textView?.string = doc.text
        recheck(immediate: true)
    }

    func textChanged(_ new: String, tool: Bool = false) {
        guard new != text else { return }
        activity.record(tool: tool)
        aiTask?.cancel()
        revision = UUID(); activeAIRequest = UUID(); aiChecking = false
        let delta = (new as NSString).length - (text as NSString).length
        text = new
        // Shift suggestions after an edit so underlines stay on the right words until the next check.
        if let tv = textView {
            let caret = tv.selectedRange().location
            let shift: (Issue) -> Issue? = { i in
                var i = i
                if i.range.location >= caret - max(0, delta) { i.range.location += delta }
                return TextUtil.substring(new, i.range) == i.original ? i : nil
            }
            aiIssues = aiIssues.compactMap(shift)
            issues = issues.compactMap(shift)
            applyHighlights()
        } else {
            aiIssues = []
            issues = issues.filter { TextUtil.substring(new, $0.range) == $0.original }
        }
        persist()
        recheck(immediate: false)
    }

    func persist() {
        guard let id = docID, let idx = store.documents.firstIndex(where: { $0.id == id }) else { return }
        store.documents[idx].text = text
        store.documents[idx].goals = goals
        store.documents[idx].ignoredKeys = ignored
        store.documents[idx].modified = Date()
    }

    func recheck(immediate: Bool) {
        checkTask?.cancel()
        revision = UUID(); activeAIRequest = UUID(); aiChecking = false
        aiTask?.cancel()
        if !store.prefs.aiChecks { aiTask?.cancel(); aiIssues = []; activeAIRequest = UUID(); aiChecking = false }
        checkTask = Task {
            if !immediate { try? await Task.sleep(nanoseconds: 250_000_000) }
            guard !Task.isCancelled else { return }
            runRules()
            scheduleAI()
        }
    }

    private func key(_ i: Issue) -> String { "\(i.kind)|\(i.original.lowercased())" }

    private func runRules() {
        let opts = CheckOptions.from(store.prefs, goals: goals)
        var found = RuleEngine.check(text, options: opts)
        let ruleRanges = found
        aiIssues = aiIssues.filter { TextUtil.substring(text, $0.range) == $0.original }
        for a in aiIssues where !ruleRanges.contains(where: { NSIntersectionRange($0.range, a.range).length > 0 }) {
            found.append(a)
        }
        let previousSelection = issues.first { $0.id == selectedIssueID }
        issues = found.filter { !ignored.contains(key($0)) && (!store.prefs.correctnessOnly || $0.group == .correctness) }.sorted { $0.range.location < $1.range.location }
        scheduleMetrics()
        if let previousSelection {
            selectedIssueID = issues.first { $0.range == previousSelection.range && $0.kind == previousSelection.kind && $0.original == previousSelection.original }?.id
        }
        applyHighlights()
    }

    private var metricsTask: Task<Void, Never>?

    /// Scores, readability and tone cover the whole document; they're refreshed after typing pauses.
    private func scheduleMetrics() {
        metricsTask?.cancel()
        let quick = (text as NSString).length < 20_000
        metricsTask = Task { @MainActor [weak self] in
            if !quick { try? await Task.sleep(nanoseconds: 900_000_000) }
            guard let self, !Task.isCancelled else { return }
            self.metrics = Metrics.compute(self.text, issues: self.issues)
        }
    }

    private func scheduleAI() {
        aiTask?.cancel()
        guard store.prefs.aiChecks, AIEngine.available else { aiIssues = []; return }
        aiTask = Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard !Task.isCancelled, text != lastAIText, TextUtil.wordCount(text) >= 4 else { return }
            await runAI()
        }
    }

    func runAI() async {
        guard AIEngine.available, !Task.isCancelled else { return }
        let snapshot = text
        let checkedRevision = revision
        let request = UUID()
        activeAIRequest = request
        aiChecking = true
        defer { if activeAIRequest == request { aiChecking = false } }
        let found = await AIEngine.deepCheck(snapshot, goals: goals, dialect: store.prefs.dialect, brand: store.prefs.brandTone,
                                             existing: issues.filter { $0.source != .ai })
        guard !Task.isCancelled, snapshot == text, checkedRevision == revision, activeAIRequest == request else { return }
        lastAIText = snapshot
        aiIssues = found
        runRules()
    }

    // MARK: Actions

    @discardableResult func accept(_ issue: Issue, replacement: String? = nil) -> Bool {
        guard let rep = replacement ?? issue.replacements.first else { return false }
        let length = text.utf16.count
        guard issue.range.location >= 0, issue.range.length > 0, issue.range.location <= length,
              issue.range.length <= length - issue.range.location else { return false }
        guard TextUtil.substring(text, issue.range) == issue.original else { recheck(immediate: true); return false }
        var finalRep = rep
        // Removing a phrase at a sentence start: capitalize what follows.
        if rep.isEmpty, issue.range.location == 0 || TextUtil.substring(text, NSRange(location: max(0, issue.range.location - 2), length: min(2, issue.range.location))).contains(where: { ".!?\n".contains($0) }) {
            let next = NSRange(location: NSMaxRange(issue.range), length: 1)
            if NSMaxRange(next) <= (text as NSString).length {
                let ch = TextUtil.substring(text, next)
                guard replace(NSRange(location: issue.range.location, length: issue.range.length + 1), with: ch.uppercased()) else { return false }
                store.recordAccept(issue)
                return true
            }
        }
        if rep.isEmpty, issue.range.location > 0, TextUtil.substring(text, NSRange(location: issue.range.location - 1, length: 1)) == " ",
           NSMaxRange(issue.range) < (text as NSString).length, TextUtil.substring(text, NSRange(location: NSMaxRange(issue.range), length: 1)).first.map({ ",.;:!?".contains($0) }) == true {
            guard replace(NSRange(location: issue.range.location - 1, length: issue.range.length + 1), with: "") else { return false }
            store.recordAccept(issue)
            return true
        }
        if finalRep.isEmpty == false, issue.original.first?.isUppercase == true, finalRep.first?.isLowercase == true, issue.range.location == 0 {
            finalRep = finalRep.prefix(1).uppercased() + finalRep.dropFirst()
        }
        guard replace(issue.range, with: finalRep) else { return false }
        store.recordAccept(issue)
        return true
    }

    @discardableResult func replace(_ range: NSRange, with s: String) -> Bool {
        guard range.location >= 0, range.length >= 0, range.location <= text.utf16.count,
              range.length <= text.utf16.count - range.location, Range(range, in: text) != nil,
              TextUtil.substring(text, range) != s else { return false }
        if let tv = textView {
            guard tv.string == text, tv.shouldChangeText(in: range, replacementString: s) else { return false }
            tv.textStorage?.replaceCharacters(in: range, with: s)
            tv.setSelectedRange(NSRange(location: range.location + (s as NSString).length, length: 0))
            // Synchronize before AppKit notifies the delegate, so it cannot double-count the edit.
            textChanged(tv.string, tool: true)
            tv.didChangeText()
        } else {
            textChanged((text as NSString).replacingCharacters(in: range, with: s), tool: true)
        }
        return true
    }

    func dismiss(_ issue: Issue) {
        ignored.insert(key(issue))
        aiIssues.removeAll { $0.id == issue.id }
        store.stats.suggestionsDismissed += 1
        persist()
        runRules()
    }

    func addToDictionary(_ issue: Issue) {
        store.addToDictionary(issue.original)
        runRules()
    }

    func acceptAll(in group: IssueGroup? = nil) {
        // Apply from the end so earlier ranges stay valid.
        let list = visibleIssues.filter { group == nil || $0.group == group }
            .filter { !$0.replacements.isEmpty && $0.range.length < 60 }
            .sorted { $0.range.location > $1.range.location }
        var lastStart = Int.max
        textView?.undoManager?.beginUndoGrouping()
        for i in list where NSMaxRange(i.range) <= lastStart {
            accept(i)
            lastStart = i.range.location
        }
        textView?.undoManager?.endUndoGrouping()
    }

    func navigateSuggestion(backwards: Bool = false) {
        if let issue = SuggestionTools.next(visibleIssues, current: selectedIssueID, backwards: backwards) { select(issue) }
    }

    func fixCorrectness() {
        let list = visibleIssues.filter { $0.group == .correctness && !$0.replacements.isEmpty && $0.range.length <= 80 }.sorted { $0.range.location > $1.range.location }
        var last = Int.max
        textView?.undoManager?.beginUndoGrouping()
        defer { textView?.undoManager?.endUndoGrouping() }
        for issue in list where NSMaxRange(issue.range) <= last {
            if accept(issue) { last = issue.range.location }
        }
    }

    var hasSuggestionFilters: Bool { filter != nil || !suggestionQuery.isEmpty || aiOnly || correctnessFocus }

    func clearSuggestionFilters() {
        filter = nil; suggestionQuery = ""; aiOnly = false
        if correctnessFocus { correctnessFocus = false }
        applyHighlights()
    }

    func select(_ issue: Issue) {
        guard TextUtil.substring(text, issue.range) == issue.original else { return }
        selectedIssueID = issue.id
        textView?.scrollRangeToVisible(issue.range)
        textView?.showFindIndicator(for: issue.range)
    }

    func setText(_ s: String) {
        let full = NSRange(location: 0, length: (text as NSString).length)
        replace(full, with: s)
    }

    func replaceSelectionOrAll(_ s: String) {
        guard let tv = textView else { setText(s); return }
        let r = tv.selectedRange()
        if r.length > 0 { replace(r, with: s) } else { setText(s) }
    }

    var selectedOrAllText: String {
        if let tv = textView, tv.selectedRange().length > 0 { return TextUtil.substring(text, tv.selectedRange()) }
        return text
    }

    func insertAtCursor(_ s: String) {
        guard let tv = textView else { setText(text + s); return }
        replace(tv.selectedRange(), with: s)
    }

    func applyWritingTool(_ tool: WritingTool) {
        guard !text.isEmpty else { return }
        let selected = textView?.selectedRange() ?? NSRange(location: 0, length: 0)
        let range = selected.length > 0 ? selected : NSRange(location: 0, length: (text as NSString).length)
        let original = TextUtil.substring(text, range)
        if replace(range, with: tool.apply(original)) { status = "\(tool.label) applied. Undo with ⌘Z." }
        else { status = "No change needed." }
    }

    // MARK: Underlines

    func applyHighlights() {
        guard let tv = textView, let lm = tv.layoutManager else { return }
        let full = NSRange(location: 0, length: (tv.string as NSString).length)
        lm.removeTemporaryAttribute(.underlineStyle, forCharacterRange: full)
        lm.removeTemporaryAttribute(.underlineColor, forCharacterRange: full)
        lm.removeTemporaryAttribute(.backgroundColor, forCharacterRange: full)
        for i in visibleIssues where i.range.location >= 0 && i.range.location <= full.length && i.range.length <= full.length - i.range.location {
            guard TextUtil.substring(tv.string, i.range) == i.original else { continue }
            let style: NSUnderlineStyle = i.range.length > 40 ? [.single, .patternDot] : [.thick, .single]
            lm.addTemporaryAttributes([.underlineStyle: style.rawValue, .underlineColor: i.group.nsColor], forCharacterRange: i.range)
            if i.id == selectedIssueID {
                lm.addTemporaryAttribute(.backgroundColor, value: i.group.nsColor.withAlphaComponent(0.18), forCharacterRange: i.range)
            }
        }
    }

    func issue(at index: Int) -> Issue? {
        issues.filter { NSLocationInRange(index, $0.range) }.min { $0.range.length < $1.range.length }
    }
}
