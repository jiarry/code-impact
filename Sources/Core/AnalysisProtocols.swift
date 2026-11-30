public protocol GitAnalysisProviding: Sendable {
    func analyze(_ request: AnalysisRequest) async throws -> GitAnalysis
}

public protocol SwiftAnalysisProviding: Sendable {
    func analyze(_ request: AnalysisRequest, gitAnalysis: GitAnalysis) async throws -> SwiftAnalysis
}

public protocol DependencyAnalysisProviding: Sendable {
    func analyze(
        _ request: AnalysisRequest,
        gitAnalysis: GitAnalysis,
        swiftAnalysis: SwiftAnalysis
    ) async throws -> DependencyAnalysis
}

public protocol AIAnalysisProviding: Sendable {
    var providerIdentifier: String { get }

    func analyze(_ result: AnalysisResult) async throws -> AIInsight
}

public enum ReportFormat: String, Sendable, Codable, CaseIterable {
    case text
    case json
    case markdown
}

public struct GeneratedReport: Sendable, Equatable {
    public var format: ReportFormat
    public var contents: String

    public init(format: ReportFormat, contents: String) {
        self.format = format
        self.contents = contents
    }
}

public protocol ReportGenerating: Sendable {
    func generate(from result: AnalysisResult, format: ReportFormat) throws -> GeneratedReport
}
