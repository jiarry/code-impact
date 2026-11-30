// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SwiftImpact",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "swift-impact", targets: ["CLI"]),
        .library(name: "SwiftImpactCore", targets: ["Core"]),
        .library(name: "SwiftImpactGitAnalyzer", targets: ["GitAnalyzer"]),
        .library(name: "SwiftImpactSwiftAnalyzer", targets: ["SwiftAnalyzer"]),
        .library(name: "SwiftImpactDependencyAnalyzer", targets: ["DependencyAnalyzer"]),
        .library(name: "SwiftImpactAIAnalyzer", targets: ["AIAnalyzer"]),
        .library(name: "SwiftImpactReportGenerator", targets: ["ReportGenerator"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.5.0"),
    ],
    targets: [
        .target(name: "Core"),
        .target(name: "GitAnalyzer", dependencies: ["Core"]),
        .target(name: "SwiftAnalyzer", dependencies: ["Core"]),
        .target(name: "DependencyAnalyzer", dependencies: ["Core"]),
        .target(name: "AIAnalyzer", dependencies: ["Core"]),
        .target(name: "ReportGenerator", dependencies: ["Core"]),
        .executableTarget(
            name: "CLI",
            dependencies: [
                "Core", "GitAnalyzer", "SwiftAnalyzer", "DependencyAnalyzer",
                "AIAnalyzer", "ReportGenerator",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
        .testTarget(name: "GitAnalyzerTests", dependencies: ["GitAnalyzer", "Core"]),
        .testTarget(name: "SwiftAnalyzerTests", dependencies: ["SwiftAnalyzer", "Core"]),
        .testTarget(name: "DependencyAnalyzerTests", dependencies: ["DependencyAnalyzer", "Core"]),
        .testTarget(name: "AIAnalyzerTests", dependencies: ["AIAnalyzer", "Core"]),
        .testTarget(name: "ReportGeneratorTests", dependencies: ["ReportGenerator", "Core"]),
    ]
)
