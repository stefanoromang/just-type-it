import Foundation

enum InterfaceLanguage: String, Codable {
    case english = "en", spanish = "es"

    func text(_ label: String) -> String {
        self == .spanish ? Self.translations[label] ?? label : label
    }

    private static let translations: [String: String] = {
        guard let url = Bundle.main.url(forResource: "interface-es", withExtension: "json") ?? Bundle.module.url(forResource: "interface-es", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }()
}
