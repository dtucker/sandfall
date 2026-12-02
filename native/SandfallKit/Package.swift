// swift-tools-version: 6.0
// SandfallKit: the game without any UI. Levels, the sand engine, progress. No UIKit or SwiftUI here, so it builds
// and tests on Linux CI as well as in the app.
import PackageDescription

let package = Package(
    name: "SandfallKit",
    platforms: [.iOS("26.0"), .macOS("15.0")],
    products: [.library(name: "SandfallKit", targets: ["SandfallKit"])],
    targets: [
        // The sand engine runs optimised even in Debug app builds, so a build run from Xcode plays at full speed
        // (an unoptimised step is several times slower). Linux CI already tests with -c release.
        .target(name: "SandfallKit", swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]),
        .testTarget(name: "SandfallKitTests", dependencies: ["SandfallKit"]),
    ]
)
