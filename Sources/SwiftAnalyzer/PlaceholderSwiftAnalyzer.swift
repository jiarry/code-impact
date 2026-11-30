import Core

/// A placeholder reserved for future SwiftSyntax-based syntax and declaration analysis.
public struct PlaceholderSwiftAnalyzer: SwiftAnalysisProviding {
    public init() {}

    public func analyze(
        _ request: AnalysisRequest,
        gitAnalysis: GitAnalysis
    ) async throws -> SwiftAnalysis {
        SwiftAnalysis()
    }
}
