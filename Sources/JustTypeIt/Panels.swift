// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import SwiftUI

struct ScoreRing: View {
    let score: Int
    var size: CGFloat = 64
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var color: Color {
        score >= 85 ? .green : score >= 65 ? .orange : .red
    }
    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.1), lineWidth: size * 0.1)
            Circle().trim(from: 0, to: CGFloat(score) / 100).stroke(color, style: StrokeStyle(lineWidth: size * 0.1, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(score)").font(.system(size: size * 0.34, weight: .bold, design: .rounded)).monospacedDigit()
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: score)
    }
}

// MARK: Suggestions

struct SuggestionsPanel: View {
    @ObservedObject var model: EditorModel
    @ObservedObject private var store = Store.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                BrandMark(size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Make your words shine.").font(.system(size: 16, weight: .semibold))
                    Text(model.aiChecking ? "AI is reviewing…" : "\(model.issues.count) suggestion\(model.issues.count == 1 ? "" : "s") · on-device checks")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Menu {
                    Button("Fix visible suggestions") { model.acceptAll() }
                        .disabled(!model.visibleIssues.contains { !$0.replacements.isEmpty })
                    Button("Fix visible correctness issues") { model.fixCorrectness() }
                        .disabled(!model.visibleIssues.contains { $0.group == .correctness && !$0.replacements.isEmpty })
                    Divider()
                    Toggle("Correctness only", isOn: $model.correctnessFocus)
                    Toggle("AI suggestions only", isOn: $model.aiOnly)
                    Toggle("Priority order", isOn: $model.priorityOrder)
                    if model.hasSuggestionFilters { Button("Clear filters") { model.clearSuggestionFilters() } }
                } label: { Image(systemName: "slider.horizontal.3") }
                .menuStyle(.borderlessButton).fixedSize().accessibilityLabel("Review options").help("Filters and batch corrections")
            }
            .padding(16)
            .background(Brand.panel)
            Rectangle().fill(Brand.glow).frame(height: 2).opacity(0.55).padding(.horizontal, 16).padding(.bottom, 12)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 112))], spacing: 6) {
                chip(nil, "All", model.issues.count, .accentColor)
                ForEach(IssueGroup.allCases) { g in chip(g, g.label, model.issues.filter { $0.group == g }.count, g.color) }
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search suggestions", text: $model.suggestionQuery).textFieldStyle(.plain)
                .accessibilityLabel("Search suggestions")
                if !model.suggestionQuery.isEmpty {
                    Button { model.suggestionQuery = "" } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("Clear suggestion search")
                }
            }.padding(10).background(RoundedRectangle(cornerRadius: 10).fill(Brand.paper))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Brand.edge.opacity(0.7)))
                .padding(.horizontal, 16).padding(.bottom, 10)
            HStack {
                Text("\(model.visibleIssues.count) shown\(model.aiOnly ? " · AI only" : "")\(model.correctnessFocus ? " · correctness" : "")")
                    .foregroundStyle(.secondary)
                if model.hasSuggestionFilters { Button("Reset") { model.clearSuggestionFilters() }.buttonStyle(.link) }
                Spacer()
                Button { model.navigateSuggestion(backwards: true) } label: { Image(systemName: "chevron.up") }.help("Previous suggestion")
                    .accessibilityLabel("Previous suggestion").disabled(model.visibleIssues.isEmpty)
                Button { model.navigateSuggestion() } label: { Image(systemName: "chevron.down") }.help("Next suggestion")
                    .accessibilityLabel("Next suggestion").disabled(model.visibleIssues.isEmpty)
            }.font(.caption).controlSize(.small).padding(.horizontal, 16).padding(.bottom, 12)
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        if model.visibleIssues.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: model.hasSuggestionFilters ? "line.3.horizontal.decrease.circle" : "checkmark.bubble")
                                    .font(.system(size: 30, weight: .light)).foregroundStyle(.secondary)
                                Text(model.text.isEmpty ? "Your words, a little clearer." : model.hasSuggestionFilters ? "No matching suggestions" : "No suggestions found")
                                    .font(.headline)
                                Text(model.text.isEmpty ? "Start writing. Grammar checks appear as you pause." : model.hasSuggestionFilters ? "Try another search or clear the filters." : "Keep writing—or run an AI review for a second look.")
                                    .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                                if model.hasSuggestionFilters { Button("Clear filters") { model.clearSuggestionFilters() } }
                            }.padding(.horizontal, 20).padding(.top, 44)
                        }
                        ForEach(model.visibleIssues) { i in IssueCard(issue: i, model: model).id(i.id) }
                    }
                    .padding(12)
                }
                .onChange(of: model.selectedIssueID) { _, id in
                    if let id { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { proxy.scrollTo(id, anchor: .center) } }
                }
            }
        }
        .background(Brand.canvas)
        .onChange(of: model.suggestionQuery) { _, _ in model.applyHighlights() }
        .onChange(of: model.aiOnly) { _, _ in model.applyHighlights() }
    }

    private func chip(_ g: IssueGroup?, _ label: String, _ n: Int, _ color: Color) -> some View {
        Button { model.filter = g; model.applyHighlights() } label: {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 5, height: 5)
                Text(label).font(.system(size: 11, weight: .medium)).lineLimit(1)
                Spacer(minLength: 0)
                Text("\(n)").font(.system(size: 11, weight: .semibold)).monospacedDigit().foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8).fill(model.filter == g ? color.opacity(0.16) : Brand.card))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(model.filter == g ? color.opacity(0.6) : Brand.edge.opacity(0.45)))
        }.buttonStyle(.plain).accessibilityLabel("\(label), \(n) suggestions")
            .accessibilityAddTraits(model.filter == g ? [.isSelected] : [])
    }
}

// MARK: Tone

struct TonePanel: View {
    @ObservedObject var model: EditorModel
    @VState private var target = "Confident"
    @VState private var working = false
    let targets = ["Confident", "Friendly", "Formal", "Diplomatic", "Persuasive", "Empathetic", "Concise", "Casual", "Enthusiastic", "Professional"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("How your text sounds").font(.headline)
                ForEach(model.metrics.tones) { t in
                    HStack {
                        Text(t.emoji).font(.title2)
                        Text(t.name)
                        Spacer()
                        ProgressView(value: t.strength).frame(width: 110)
                    }
                }
                Divider()
                meter("Formality", model.metrics.formalityScore, "Casual", "Formal")
                meter("Sentiment", (model.metrics.sentiment + 1) / 2, "Negative", "Positive")
                Divider()
                Text("Adjust tone").font(.headline)
                Text("Rewrite the selection (or the whole document) to sound different, using on-device AI.").font(.callout).foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 8) {
                    ForEach(targets, id: \.self) { t in
                        Button(t) { target = t; adjust() }.buttonStyle(.bordered).disabled(working || !AIEngine.available)
                    }
                }
                if working { ProgressView("Rewriting as \(target.lowercased())…").controlSize(.small) }
                if !AIEngine.available { Text(AIEngine.unavailableReason).font(.caption).foregroundStyle(.orange) }
                if !Store.shared.prefs.brandTone.isEmpty {
                    Divider()
                    Label("Brand tone: \(Store.shared.prefs.brandTone)", systemImage: "building.2").font(.callout)
                    Button("Match brand tone") { target = "brand"; adjust() }.disabled(working || !AIEngine.available)
                }
            }
            .padding(16)
        }
    }

    private func meter(_ title: String, _ v: Double, _ lo: String, _ hi: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.weight(.semibold))
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(LinearGradient(colors: [.orange.opacity(0.4), .blue.opacity(0.4)], startPoint: .leading, endPoint: .trailing)).frame(height: 6)
                    Circle().fill(.white).shadow(radius: 1).frame(width: 14).offset(x: max(0, min(g.size.width - 14, g.size.width * v - 7)))
                }
            }.frame(height: 14)
            HStack { Text(lo); Spacer(); Text(hi) }.font(.caption2).foregroundStyle(.secondary)
        }
    }

    private func adjust() {
        let src = model.selectedOrAllText
        guard !src.isEmpty else { return }
        working = true
        let instr = target == "brand"
            ? "Rewrite the text to match this brand voice: \(Store.shared.prefs.brandTone)."
            : "Rewrite the text so it sounds \(target.lowercased()), keeping every point and fact."
        Task {
            if let r = await AIEngine.transform(src, instr, goals: model.goals, brand: Store.shared.prefs.brandTone) { model.replaceSelectionOrAll(r) }
            working = false
        }
    }
}

// MARK: Scores

struct ScoresPanel: View {
    @ObservedObject var model: EditorModel
    @ObservedObject var store = Store.shared

    var body: some View {
        let m = model.metrics
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    ScoreRing(score: m.overall, size: 80)
                    VStack(alignment: .leading) {
                        Text("Performance").font(.title3.bold())
                        Text("Based on suggestions per 100 words and your goals.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                ForEach(IssueGroup.allCases) { g in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle().fill(g.color).frame(width: 8)
                            Text(g.label).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(m.groupScores[g] ?? 100)").monospacedDigit().bold()
                        }
                        ProgressView(value: Double(m.groupScores[g] ?? 100), total: 100).tint(g.color)
                        Text(g.blurb).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Divider()
                Text("Readability").font(.headline)
                grid([
                    ("Readability score", "\(Int(m.readability))", m.readabilityLabel),
                    ("Grade level", String(format: "%.1f", m.gradeLevel), "Flesch–Kincaid"),
                    ("Avg. sentence", String(format: "%.1f words", m.avgSentenceLength), m.avgSentenceLength > 22 ? "Try shorter sentences" : "Good"),
                    ("Avg. word", String(format: "%.1f letters", m.avgWordLength), ""),
                ])
                Text("Vocabulary").font(.headline)
                grid([
                    ("Unique words", String(format: "%.0f%%", m.uniqueWords), "Variety"),
                    ("Rare words", String(format: "%.0f%%", m.rareWords), "Long, uncommon words"),
                ])
                Text("Counts").font(.headline)
                grid([
                    ("Words", "\(m.words)", ""), ("Characters", "\(m.characters)", ""),
                    ("Sentences", "\(m.sentences)", ""), ("Paragraphs", "\(m.paragraphs)", ""),
                    ("Reading time", formatTime(m.readingTime), ""), ("Speaking time", formatTime(m.speakingTime), ""),
                ])
                Divider()
                Text("Your progress").font(.headline)
                grid([
                    ("Fixes accepted", "\(store.stats.suggestionsAccepted)", "All time"),
                    ("Dismissed", "\(store.stats.suggestionsDismissed)", ""),
                ])
                if !store.stats.mistakesByKind.isEmpty {
                    Text("Your most common fixes").font(.subheadline.weight(.semibold))
                    ForEach(store.stats.mistakesByKind.sorted { $0.value > $1.value }.prefix(5), id: \.key) { k, v in
                        HStack { Text(k); Spacer(); Text("\(v)").monospacedDigit().foregroundStyle(.secondary) }.font(.callout)
                    }
                }
            }
            .padding(16)
        }
    }

    private func formatTime(_ minutes: Double) -> String {
        let s = Int(minutes * 60)
        return s < 60 ? "\(s) sec" : "\(s / 60) min \(s % 60) sec"
    }

    private func grid(_ items: [(String, String, String)]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 10) {
            ForEach(items, id: \.0) { t, v, sub in
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(.caption).foregroundStyle(.secondary)
                    Text(v).font(.title3.weight(.semibold)).monospacedDigit()
                    if !sub.isEmpty { Text(sub).font(.caption2).foregroundStyle(.secondary) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10).background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.04)))
            }
        }
    }
}
