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
    static let action = Color(nsColor: adaptive("writingAction", light: (0.035, 0.39, 0.29), dark: (0.47, 0.86, 0.69)))
    static let sidebarInk = Color(nsColor: adaptive("sidebarInk", light: (0.12, 0.15, 0.14), dark: (0.92, 0.96, 0.93)))
    static let canvasColor = adaptive("brandCanvas", light: (0.94, 0.96, 0.945), dark: (0.09, 0.12, 0.11))
    static let panelColor = adaptive("brandPanel", light: (0.97, 0.98, 0.965), dark: (0.115, 0.145, 0.135))
    static let paperColor = adaptive("brandPaper", light: (0.985, 0.995, 0.98), dark: (0.105, 0.13, 0.12))
    static let cardColor = adaptive("brandCard", light: (1, 1, 1), dark: (0.15, 0.185, 0.17))
    static let canvas = Color(nsColor: canvasColor)
    static let panel = Color(nsColor: panelColor)
    static let paper = Color(nsColor: paperColor)
    static let card = Color(nsColor: cardColor)
    static let edge = Color(nsColor: adaptive("brandEdge", light: (0.80, 0.85, 0.81), dark: (0.30, 0.36, 0.33)))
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

// Standard modes keep the existing adaptive colors. SR modes use fixed sRGB values,
// so switching between two light (or two dark) palettes also invalidates the view.
extension WritingAppearance {
    var isSR: Bool { self == .srLight || self == .srDark }
    private func sr(_ light: Int, _ dark: Int) -> NSColor {
        let rgb = self == .srDark ? dark : light
        return NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }
    var canvas: Color { isSR ? Color(nsColor: sr(0xeef6f9, 0x000000)) : Brand.canvas }
    var panel: Color { isSR ? card : Brand.panel }
    var paperColor: NSColor { isSR ? sr(0xffffff, 0x0a0b10) : Brand.paperColor }
    var paper: Color { Color(nsColor: paperColor) }
    var card: Color { isSR ? paper : Brand.card }
    var textColor: NSColor { isSR ? sr(0x0a2230, 0xf2f5ff) : .textColor }
    var ink: Color? { isSR ? Color(nsColor: textColor) : nil }
    var sidebarInk: Color { ink ?? Brand.sidebarInk }
    var action: Color { isSR ? Color(nsColor: sr(0xe60012, 0xff1a1a)) : Brand.action }
    var actionText: Color { isSR ? Color(nsColor: sr(0xb8000f, 0xff5c5c)) : Brand.action }
    var secondaryAccent: Color { isSR ? Color(nsColor: sr(0x1447e6, 0xfff200)) : Brand.violet }
    var edge: Color { isSR ? sidebarInk.opacity(0.32) : Brand.edge }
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
    @ObservedObject private var theme = WritingTheme.shared
    private var appearance: WritingAppearance { theme.mode }
    var selected = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.callout.weight(.medium))
            .padding(.horizontal, 11).padding(.vertical, 9)
            .foregroundStyle(.primary)
            .background(RoundedRectangle(cornerRadius: 10).fill(selected ? appearance.action.opacity(0.14) : appearance.card))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? appearance.action : appearance.edge.opacity(0.65)))
            .opacity(!enabled ? 0.45 : configuration.isPressed ? 0.7 : 1)
    }
}

struct OriginStory: View {
    @ObservedObject private var theme = WritingTheme.shared
    private var appearance: WritingAppearance { theme.mode }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) { BrandMark(size: 56); VStack(alignment: .leading, spacing: 4) { Text("The story behind it").font(.title2.bold()); Text("Why Stefano Roman Gunness built Just Type It, in 3 steps.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } }
            Text("The mission is simple: give good ideas a clearer way forward.").font(.callout).foregroundStyle(.secondary)
            step("01", "Start with the idea.", "Your next opportunity may begin with a single message. Just Type It is built to help you move beyond hesitation, get the first draft down, and focus on what you want to say.")
            step("02", "Make clarity a daily advantage.", "Bring writing support into your everyday work. Review grammar, refine your tone, and write in English and Spanish—with suggestions in supported apps, closer to the moment you need them.")
            step("03", "Move forward. Stay yourself.", "Professional should never mean impersonal. Choose the changes that serve your message and keep your voice. Free and open source, Just Type It puts you—not the assistant—in charge.")
            Rectangle().fill(appearance.isSR ? LinearGradient(colors: [appearance.action, appearance.secondaryAccent], startPoint: .leading, endPoint: .trailing) : Brand.glow).frame(height: 2).accessibilityHidden(true)
            Text("Start with one message. Make it clearer. Make it yours.").font(.headline).fixedSize(horizontal: false, vertical: true)
        }.padding(28).frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(appearance.canvas)
    }
    private func step(_ number: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) { Text(number).font(.title2.monospacedDigit().bold()).foregroundStyle(appearance.secondaryAccent); VStack(alignment: .leading, spacing: 4) { Text(title).font(.headline); Text(detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } }
    }
}
