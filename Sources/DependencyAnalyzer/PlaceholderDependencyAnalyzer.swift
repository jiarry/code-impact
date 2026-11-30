import Core

/// A placeholder for future dependency graph and affected-module analysis.
public struct PlaceholderDependencyAnalyzer: DependencyAnalysisProviding {
    public init() {}

    public func analyze(
        _ request: AnalysisRequest,
        gitAnalysis: GitAnalysis,
        swiftAnalysis: SwiftAnalysis
    ) async throws -> DependencyAnalysis {
        DependencyAnalysis()
    }
}
