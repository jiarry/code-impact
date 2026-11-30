import Core

/// A non-mutating placeholder until shell-based Git inspection is implemented.
public struct PlaceholderGitAnalyzer: GitAnalysisProviding {
    public init() {}

    public func analyze(_ request: AnalysisRequest) async throws -> GitAnalysis {
        GitAnalysis()
    }
}
