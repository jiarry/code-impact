import Testing
import Core
@testable import AIAnalyzer

@Test func noOpProviderCanBePluggedIn() async throws {
    let result = AnalysisResult(
        git: GitAnalysis(),
        swift: SwiftAnalysis(),
        dependencies: DependencyAnalysis()
    )
    let insight = try await NoOpAIProvider().analyze(result)

    #expect(insight.provider == "none")
}
