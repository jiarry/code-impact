import Foundation
import Testing
import Core
@testable import SwiftAnalyzer

@Test func placeholderReturnsEmptySwiftAnalysis() async throws {
    let result = try await PlaceholderSwiftAnalyzer().analyze(
        AnalysisRequest(projectURL: URL(fileURLWithPath: "/tmp/project")),
        gitAnalysis: GitAnalysis()
    )

    #expect(result.declarations.isEmpty)
}
