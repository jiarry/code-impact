public struct ImpactAnalysisEngine: Sendable {
    private let gitAnalyzer: any GitAnalysisProviding
    private let swiftAnalyzer: any SwiftAnalysisProviding
    private let dependencyAnalyzer: any DependencyAnalysisProviding
    private let aiAnalyzers: [any AIAnalysisProviding]

    public init(
        gitAnalyzer: any GitAnalysisProviding,
        swiftAnalyzer: any SwiftAnalysisProviding,
        dependencyAnalyzer: any DependencyAnalysisProviding,
        aiAnalyzers: [any AIAnalysisProviding] = []
    ) {
        self.gitAnalyzer = gitAnalyzer
        self.swiftAnalyzer = swiftAnalyzer
        self.dependencyAnalyzer = dependencyAnalyzer
        self.aiAnalyzers = aiAnalyzers
    }

    public func analyze(_ request: AnalysisRequest) async throws -> AnalysisResult {
        let git = try await gitAnalyzer.analyze(request)
        let swift = try await swiftAnalyzer.analyze(request, gitAnalysis: git)
        let dependencies = try await dependencyAnalyzer.analyze(
            request,
            gitAnalysis: git,
            swiftAnalysis: swift
        )
        var result = AnalysisResult(git: git, swift: swift, dependencies: dependencies)

        for analyzer in aiAnalyzers {
            result.aiInsights.append(try await analyzer.analyze(result))
        }

        return result
    }
}
