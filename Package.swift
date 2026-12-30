// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SQLQuest",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "SQLQuest",
            path: "SQLQuest.swiftpm",
            exclude: ["Package.swift", "AppIcon.png"]
        )
    ]
)
