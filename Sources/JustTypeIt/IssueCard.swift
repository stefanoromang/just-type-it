// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import SwiftUI

/// One suggestion: what's wrong, why, and one-click fixes.
struct IssueCard: View {
    let issue: Issue
    @ObservedObject var model: EditorModel
    var compact = false
    var onDone: () -> Void = {}
    @VState private var expanded = false
    @VState private var rewrites: [String] = []
    @VState private var loadingRewrites = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Circle().fill(issue.group.color).frame(width: 6, height: 6)
                Text(issue.title).font(.callout.weight(.semibold)).lineLimit(2)
                Spacer()
                if issue.source == .ai { Label("AI", systemImage: "sparkles").font(.caption2).foregroundStyle(.purple) }
            }
            if !issue.replacements.isEmpty {
                fixRow
            } else if issue.range.length <= 60 {
                Text(issue.original).font(.callout).strikethrough(false).foregroundStyle(.primary).lineLimit(2)
            }
            if compact || expanded || model.selectedIssueID == issue.id {
                Text(issue.explanation).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if issue.replacements.isEmpty, issue.range.length > 20, AIEngine.available { rewriteBlock }
                actions
            }
            if !compact {
                Button(expanded || model.selectedIssueID == issue.id ? "Hide explanation" : "Why this suggestion?") {
                    if expanded || model.selectedIssueID == issue.id { expanded = false; model.selectedIssueID = nil }
                    else { expanded = true; model.select(issue) }
                }.buttonStyle(.link).font(.caption)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(Brand.card))
        .overlay(alignment: .leading) { RoundedRectangle(cornerRadius: 2).fill(issue.group.color.opacity(0.75)).frame(width: 3).padding(.vertical, 18) }
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(model.selectedIssueID == issue.id ? Brand.violet.opacity(0.65) : Brand.edge.opacity(0.5), lineWidth: 1))
        .shadow(color: .black.opacity(0.07), radius: 7, y: 3)
    }

    private var fixRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            if issue.range.length <= 80 {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(issue.original.trimmingCharacters(in: .whitespaces)).strikethrough().foregroundStyle(.secondary).lineLimit(3)
                    Image(systemName: "arrow.right").font(.caption).foregroundStyle(.secondary)
                }
            }
            FlowButtons(options: issue.replacements, color: issue.group.color) { rep in
                if model.accept(issue, replacement: rep) { onDone() }
            }
        }
    }

    private var rewriteBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            if rewrites.isEmpty {
                Button {
                    loadingRewrites = true
                    Task {
                        rewrites = await AIEngine.rewriteSentence(issue.original, goals: model.goals, brand: Store.shared.prefs.brandTone)
                        loadingRewrites = false
                    }
                } label: {
                    Label(loadingRewrites ? "Writing…" : "Suggest rewrites", systemImage: "sparkles")
                }
                .disabled(loadingRewrites)
            }
            ForEach(rewrites, id: \.self) { r in
                Button { if model.accept(issue, replacement: r) { onDone() } } label: {
                    Text(r).frame(maxWidth: .infinity, alignment: .leading).padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(issue.group.color.opacity(0.1)))
                }.buttonStyle(.plain)
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 12) {
            Button { model.dismiss(issue); onDone() } label: { Label("Dismiss", systemImage: "xmark") }
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(SuggestionTools.copyText(issue), forType: .string)
            } label: { Label("Copy fix", systemImage: "doc.on.doc") }
            if issue.kind.hasPrefix("Spelling") {
                Button { model.addToDictionary(issue); onDone() } label: { Label("Add to dictionary", systemImage: "book") }
            }
        }
        .buttonStyle(.borderless)
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

struct FlowButtons: View {
    let options: [String]
    let color: Color
    let action: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(options.prefix(4).enumerated()), id: \.offset) { _, o in
                Button { action(o) } label: {
                    Text(o.isEmpty ? "Remove" : o)
                         .font(.callout.weight(.semibold))
                        .foregroundStyle(.primary)
                         .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(color.opacity(0.14)))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(color.opacity(0.35)))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(o.isEmpty ? "Remove flagged text" : "Replace with \(o)")
            }
        }
    }
}
