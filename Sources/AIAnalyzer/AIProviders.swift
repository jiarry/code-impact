import Core

/// Registry types for opt-in AI integrations. The core engine does not require a provider.
public struct NoOpAIProvider: AIAnalysisProviding {
    public var providerIdentifier: String { "none" }

    public init() {}

    public func analyze(_ result: AnalysisResult) async throws -> AIInsight {
        AIInsight(provider: providerIdentifier, summary: "AI analysis is disabled.")
    }
}
