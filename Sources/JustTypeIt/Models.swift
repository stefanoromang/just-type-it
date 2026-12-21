// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import Foundation
import SwiftUI

/// The four suggestion groups, mirroring how writing feedback is usually organized.
enum IssueGroup: String, Codable, CaseIterable, Identifiable {
    case correctness, clarity, engagement, delivery
    var id: String { rawValue }
    var label: String {
        switch self {
        case .correctness: "Correctness"
        case .clarity: "Clarity"
        case .engagement: "Engagement"
        case .delivery: "Delivery"
        }
    }
    var color: Color {
        switch self {
        case .correctness: Color(red: 0.89, green: 0.25, blue: 0.30)
        case .clarity: Color(red: 0.16, green: 0.48, blue: 0.95)
        case .engagement: Color(red: 0.13, green: 0.66, blue: 0.42)
        case .delivery: Color(red: 0.55, green: 0.33, blue: 0.92)
        }
    }
    var nsColor: NSColor { NSColor(color) }
    var blurb: String {
        switch self {
        case .correctness: "Spelling, grammar and punctuation"
        case .clarity: "Wordiness, passive voice, hard sentences"
        case .engagement: "Vivid words, variety, repetition"
        case .delivery: "Tone, confidence, formality, inclusivity"
        }
    }
}

/// A single suggestion in the text.
struct Issue: Identifiable, Hashable {
    var id = UUID()
    var range: NSRange
    var original: String
    var replacements: [String]
    var group: IssueGroup
    /// Short machine-readable kind, e.g. "Spelling/Misspelled".
    var kind: String
    var title: String
    var explanation: String
    var source: Source = .rules

    enum Source: String { case rules, system, ai }

    var isRewrite: Bool { original.split(separator: " ").count > 6 }
}

enum Dialect: String, Codable, CaseIterable, Identifiable {
    case american, british, canadian, australian, indian
    var id: String { rawValue }
    var label: String {
        switch self {
        case .american: "American English"
        case .british: "British English"
        case .canadian: "Canadian English"
        case .australian: "Australian English"
        case .indian: "Indian English"
        }
    }
    var spellLanguage: String {
        switch self {
        case .american: "en_US"
        case .british: "en_GB"
        case .canadian: "en_CA"
        case .australian: "en_AU"
        case .indian: "en_IN"
        }
    }
    /// Uses British-style -our / -ise / -re spellings.
    var usesBritishSpelling: Bool { self != .american }
}

enum Intent: String, Codable, CaseIterable, Identifiable {
    case inform, describe, convince, tellStory
    var id: String { rawValue }
    var label: String {
        switch self {
        case .inform: "Inform"
        case .describe: "Describe"
        case .convince: "Convince"
        case .tellStory: "Tell a story"
        }
    }
}

enum Audience: String, Codable, CaseIterable, Identifiable {
    case general, knowledgeable, expert
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

enum Formality: String, Codable, CaseIterable, Identifiable {
    case informal, neutral, formal
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

enum Domain: String, Codable, CaseIterable, Identifiable {
    case general, academic, business, technical, creative, casual, email
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

struct Goals: Codable, Hashable {
    var intent: Intent = .inform
    var audience: Audience = .knowledgeable
    var formality: Formality = .neutral
    var domain: Domain = .general

    var summary: String {
        "intent: \(intent.label), audience: \(audience.label), formality: \(formality.label), domain: \(domain.label)"
    }

    init() {}

    // Tolerant decoding: missing or unknown values fall back to defaults instead of failing.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        intent = (try? c.decode(Intent.self, forKey: .intent)) ?? .inform
        audience = (try? c.decode(Audience.self, forKey: .audience)) ?? .knowledgeable
        formality = (try? c.decode(Formality.self, forKey: .formality)) ?? .neutral
        domain = (try? c.decode(Domain.self, forKey: .domain)) ?? .general
    }
}

struct Document: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var text: String
    var goals = Goals()
    var modified = Date()
    var ignoredKeys: Set<String> = []

    init(id: UUID = UUID(), title: String, text: String, goals: Goals = Goals(), modified: Date = Date(), ignoredKeys: Set<String> = []) {
        self.id = id; self.title = title; self.text = text; self.goals = goals; self.modified = modified; self.ignoredKeys = ignoredKeys
    }

    // Tolerant decoding: a document from an older or newer version always loads.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        title = (try? c.decode(String.self, forKey: .title)) ?? ""
        text = (try? c.decode(String.self, forKey: .text)) ?? ""
        goals = (try? c.decode(Goals.self, forKey: .goals)) ?? Goals()
        modified = (try? c.decode(Date.self, forKey: .modified)) ?? Date()
        ignoredKeys = (try? c.decode(Set<String>.self, forKey: .ignoredKeys)) ?? []
    }

    var displayTitle: String {
        if !title.trimmingCharacters(in: .whitespaces).isEmpty { return title }
        let first = text.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        return first.isEmpty ? "Untitled document" : String(first.prefix(40))
    }
}

/// A team style-guide rule: flag a term and recommend another.
struct StyleRule: Codable, Identifiable, Hashable {
    var id = UUID()
    var avoid: String
    var use: String
    var note: String
}

struct Snippet: Codable, Identifiable, Hashable {
    var id = UUID()
    var trigger: String
    var text: String
}

struct Prefs: Codable {
    var interfaceLanguage: InterfaceLanguage = .english
    var dialect: Dialect = .american
    /// Languages you write in (codes from Language.all). Each paragraph is checked in its own language.
    var languages: [String] = Language.defaults
    var quickActions: [RewriteMode] = RewriteMode.primary
    var preserveDetails = false
    var correctnessOnly = false
    var wordTarget = 0
    var editorFontSize = 16.0
    var defaultGoals = Goals()
    var dictionary: [String] = []
    var styleRules: [StyleRule] = []
    var brandTone: String = ""
    var snippets: [Snippet] = [
        Snippet(trigger: ";sig", text: "Best regards,\nStefano"),
        Snippet(trigger: ";thx", text: "Thank you for your time and consideration."),
    ]
    var aiChecks = true
    var checkPassive = true
    var checkInclusive = true
    var checkHedging = true
    var checkConsistency = true
    var onlineOriginality = false
    var checkEverywhere = true
    var aiEverywhere = true
    var onboarded = false
    var autocorrect = true
    var preSendCheck = true
    var showTone = true
    var rewriteButton = true
    var offerEmailReply = true
    var launchAtLogin = true
    var excludedApps: [String] = []

    init() {}

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let def = Prefs()
        interfaceLanguage = (try? c.decode(InterfaceLanguage.self, forKey: .interfaceLanguage)) ?? .english
        dialect = (try? c.decode(Dialect.self, forKey: .dialect)) ?? def.dialect
        languages = ((try? c.decode([String].self, forKey: .languages)) ?? def.languages).filter { code in Language.all.contains { $0.code == code } }
        if languages.isEmpty { languages = def.languages }
        quickActions = RewriteMode.normalized(((try? c.decode([String].self, forKey: .quickActions)) ?? []).compactMap(RewriteMode.init(rawValue:)))
        preserveDetails = (try? c.decode(Bool.self, forKey: .preserveDetails)) ?? false
        correctnessOnly = (try? c.decode(Bool.self, forKey: .correctnessOnly)) ?? false
        wordTarget = min(100_000, max(0, (try? c.decode(Int.self, forKey: .wordTarget)) ?? 0))
        let size = (try? c.decode(Double.self, forKey: .editorFontSize)) ?? 16
        editorFontSize = size.isFinite ? min(28, max(12, size)) : 16
        defaultGoals = (try? c.decode(Goals.self, forKey: .defaultGoals)) ?? def.defaultGoals
        dictionary = (try? c.decode([String].self, forKey: .dictionary)) ?? def.dictionary
        styleRules = (try? c.decode([StyleRule].self, forKey: .styleRules)) ?? def.styleRules
        brandTone = (try? c.decode(String.self, forKey: .brandTone)) ?? def.brandTone
        snippets = (try? c.decode([Snippet].self, forKey: .snippets)) ?? def.snippets
        aiChecks = (try? c.decode(Bool.self, forKey: .aiChecks)) ?? def.aiChecks
        checkPassive = (try? c.decode(Bool.self, forKey: .checkPassive)) ?? def.checkPassive
        checkInclusive = (try? c.decode(Bool.self, forKey: .checkInclusive)) ?? def.checkInclusive
        checkHedging = (try? c.decode(Bool.self, forKey: .checkHedging)) ?? def.checkHedging
        checkConsistency = (try? c.decode(Bool.self, forKey: .checkConsistency)) ?? def.checkConsistency
        onlineOriginality = (try? c.decode(Bool.self, forKey: .onlineOriginality)) ?? def.onlineOriginality
        checkEverywhere = (try? c.decode(Bool.self, forKey: .checkEverywhere)) ?? def.checkEverywhere
        aiEverywhere = (try? c.decode(Bool.self, forKey: .aiEverywhere)) ?? def.aiEverywhere
        onboarded = (try? c.decode(Bool.self, forKey: .onboarded)) ?? def.onboarded
        autocorrect = (try? c.decode(Bool.self, forKey: .autocorrect)) ?? def.autocorrect
        preSendCheck = (try? c.decode(Bool.self, forKey: .preSendCheck)) ?? def.preSendCheck
        showTone = (try? c.decode(Bool.self, forKey: .showTone)) ?? def.showTone
        rewriteButton = (try? c.decode(Bool.self, forKey: .rewriteButton)) ?? def.rewriteButton
        offerEmailReply = (try? c.decode(Bool.self, forKey: .offerEmailReply)) ?? def.offerEmailReply
        launchAtLogin = (try? c.decode(Bool.self, forKey: .launchAtLogin)) ?? def.launchAtLogin
        excludedApps = (try? c.decode([String].self, forKey: .excludedApps)) ?? def.excludedApps
    }
}

/// Options that shape a check run.
struct CheckOptions {
    var dialect: Dialect = .american
    /// The user's languages, and the language of the text being checked right now.
    var languages: [String] = Language.defaults
    var language = "en"
    var isEnglish: Bool { language == "en" }
    var goals = Goals()
    var dictionary: Set<String> = []
    var styleRules: [StyleRule] = []
    var passive = true
    var inclusive = true
    var hedging = true
    var consistency = true
    var correctnessOnly = false

    @MainActor static func from(_ p: Prefs, goals: Goals) -> CheckOptions {
        CheckOptions(dialect: p.dialect, languages: p.languages, goals: goals, dictionary: Set(p.dictionary.map { $0.lowercased() }),
                     styleRules: p.styleRules, passive: p.checkPassive, inclusive: p.checkInclusive,
                     hedging: p.checkHedging, consistency: p.checkConsistency, correctnessOnly: p.correctnessOnly)
    }
}

/// SwiftUI's `@State` resolves to a macro that needs Xcode's plugin; this alias uses the
/// property wrapper directly so the app builds with only the Command Line Tools.
typealias VState<V> = SwiftUI.State<V>
