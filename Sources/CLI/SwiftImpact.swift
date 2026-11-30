import ArgumentParser
import Core
import DependencyAnalyzer
import Foundation
import GitAnalyzer
import ReportGenerator
import SwiftAnalyzer

@main
struct SwiftImpact: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "swift-impact",
        abstract: "Analyze the impact of Swift project changes."
    )

    @Argument(help: "Project directory to analyze.")
    var projectPath: String = "."

    @Option(name: .customLong("base"), help: "Base Git revision.")
    var baseRevision: String?

    @Option(name: .customLong("target"), help: "Target Git revision.")
    var targetRevision: String?

    @Option(name: .customLong("cursor"), help: "Cursor from a previous incremental analysis.")
    var incrementalCursor: String?

    @Option(name: .shortAndLong, help: "Output format: text or json.")
    var format: ReportFormat = .text

    mutating func run() async throws {
        let projectURL = URL(fileURLWithPath: projectPath).standardizedFileURL
        let request = AnalysisRequest(
            projectURL: projectURL,
            baseRevision: baseRevision,
            targetRevision: targetRevision,
            incrementalCursor: incrementalCursor
        )
        let engine = ImpactAnalysisEngine(
            gitAnalyzer: GitCommandAnalyzer(),
            swiftAnalyzer: PlaceholderSwiftAnalyzer(),
            dependencyAnalyzer: PlaceholderDependencyAnalyzer()
        )
        let result = try await engine.analyze(request)
        let report = try StandardReportGenerator().generate(from: result, format: format)
        print(report.contents)
    }
}

extension ReportFormat: ExpressibleByArgument {}
