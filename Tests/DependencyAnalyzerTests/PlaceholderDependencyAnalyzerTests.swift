import Foundation
import Testing
import Core
@testable import DependencyAnalyzer

@Test func placeholderReturnsEmptyDependencyAnalysis() async throws {
    let result = try await PlaceholderDependencyAnalyzer().analyze(
        AnalysisRequest(projectURL: URL(fileURLWithPath: "/tmp/project")),
        gitAnalysis: GitAnalysis(),
        swiftAnalysis: SwiftAnalysis()
    )

    #expect(result.edges.isEmpty)
    #expect(result.affectedModules.isEmpty)
}
