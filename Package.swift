// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "JustTypeIt",
    platforms: [.macOS("26.0")],
    dependencies: [.package(url: "https://github.com/sparkle-project/Sparkle.git", exact: "2.11.0")],
    targets: [
        .executableTarget(
            name: "JustTypeIt",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            path: "Sources/JustTypeIt",
            resources: [.copy("interface-es.json")],
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks", "-Xlinker", "-rpath", "-Xlinker", "@executable_path"])]
        )
    ]
)
