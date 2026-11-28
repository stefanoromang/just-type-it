// Just Type It – created by Stefano Roman Gunness · MIT License
import SwiftUI

enum Brand {
    private static func adaptive(_ name: String, light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> NSColor {
        NSColor(name: NSColor.Name(name)) { appearance in
            let rgb = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: rgb.0, green: rgb.1, blue: rgb.2, alpha: 1)
        }
    }
    static let violet = Color(nsColor: adaptive("brandViolet", light: (0.39, 0.25, 0.75), dark: (0.72, 0.63, 1)))
    static let cyan = Color(red: 0.14, green: 0.65, blue: 0.84)
    static let pink = Color(red: 0.86, green: 0.34, blue: 0.66)
    static let amber = Color(red: 0.95, green: 0.62, blue: 0.31)
    static let glow = LinearGradient(colors: [violet, pink, amber, cyan], startPoint: .leading, endPoint: .trailing)
    static let canvasColor = adaptive("brandCanvas", light: (0.94, 0.95, 0.985), dark: (0.055, 0.075, 0.14))
    static let panelColor = adaptive("brandPanel", light: (0.97, 0.98, 1), dark: (0.085, 0.11, 0.19))
    static let paperColor = adaptive("brandPaper", light: (0.995, 0.993, 0.98), dark: (0.075, 0.095, 0.16))
    static let cardColor = adaptive("brandCard", light: (1, 1, 1), dark: (0.115, 0.145, 0.235))
    static let canvas = Color(nsColor: canvasColor)
    static let panel = Color(nsColor: panelColor)
    static let paper = Color(nsColor: paperColor)
    static let card = Color(nsColor: cardColor)
    static let edge = Color(nsColor: adaptive("brandEdge", light: (0.77, 0.8, 0.9), dark: (0.24, 0.3, 0.45)))
    @MainActor static func textContrast(on background: NSColor, appearance: NSAppearance.Name) -> Double {
        let theme = NSAppearance(named: appearance)!
        func luminance(_ color: NSColor) -> Double {
            var resolved = NSColor.black
            theme.performAsCurrentDrawingAppearance { resolved = color.usingColorSpace(.sRGB) ?? color }
            let components = [Double(resolved.redComponent), Double(resolved.greenComponent), Double(resolved.blueComponent)].map {
                $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4)
            }
            return components[0] * 0.2126 + components[1] * 0.7152 + components[2] * 0.0722
        }
        let foreground = luminance(.labelColor), back = luminance(background)
        return (max(foreground, back) + 0.05) / (min(foreground, back) + 0.05)
    }
    @MainActor static let logo: NSImage? = {
        if let url = Bundle.main.url(forResource: "BrandLogo", withExtension: "png"), let image = NSImage(contentsOf: url) { return image }
        return NSImage(contentsOfFile: FileManager.default.currentDirectoryPath + "/assets/brand/app-icon.png")
    }()
}

struct BrandMark: View {
    var size: CGFloat = 36
    var body: some View {
        Group {
            if let image = Brand.logo { Image(nsImage: image).resizable().interpolation(.high).scaledToFit() }
            else { Image(systemName: "character.cursor.ibeam").resizable().scaledToFit().padding(7).foregroundStyle(Brand.violet) }
        }.frame(width: size, height: size).shadow(color: Brand.cyan.opacity(0.12), radius: 8, y: 2).accessibilityHidden(true)
    }
}

struct BrandActionStyle: ButtonStyle {
    var selected = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.callout.weight(.medium))
            .padding(.horizontal, 11).padding(.vertical, 9)
            .foregroundStyle(.primary)
            .background(RoundedRectangle(cornerRadius: 10).fill(selected ? Brand.violet.opacity(0.2) : Brand.card))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? Brand.violet : Brand.edge.opacity(0.65)))
            .opacity(!enabled ? 0.45 : configuration.isPressed ? 0.7 : 1)
    }
}

struct OriginStory: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) { BrandMark(size: 56); VStack(alignment: .leading) { Text("Big ideas. Fewer typos.").font(.title2.bold()); Text("The idea behind Just Type It").foregroundStyle(.secondary) } }
            Text("Why Stefano Roman Gunness built it").font(.headline)
            step("01", "Let the ideas out.", "A good thought shouldn't get stuck behind a comma. Write first; give the wording a little help afterward.")
            step("02", "Keep your voice. And your privacy.", "Sound professional, casual, or wonderfully enthusiastic—without turning every message into somebody else's voice. Local writing tools keep you in control.")
            step("03", "Bring the help to the words.", "Emails, documents, and everyday messages: the goal is less copy-paste gymnastics and more ‘yes, that's what I meant.’")
            Text("A product mission based on the creator's stated goals—not a biographical account.").font(.caption).foregroundStyle(.secondary)
        }.padding(28).frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Brand.canvas)
    }
    private func step(_ number: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) { Text(number).font(.title2.monospacedDigit().bold()).foregroundStyle(Brand.violet); VStack(alignment: .leading, spacing: 4) { Text(title).font(.headline); Text(detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } }
    }
}
