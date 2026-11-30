import Foundation
import Testing
@testable import Core

struct ImpactAnalysisEngineTests {
    @Test func runsWithoutAIProviders() async throws {
        let engine = ImpactAnalysisEngine(
            gitAnalyzer: StubGitAnalyzer(),
            swiftAnalyzer: StubSwiftAnalyzer(),
            dependencyAnalyzer: StubDependencyAnalyzer()
        )
        let result = try await engine.analyze(
            AnalysisRequest(projectURL: URL(fileURLWithPath: "/tmp/project"))
        )

        #expect(result.git.changedFiles.count == 1)
        #expect(result.aiInsights.isEmpty)
    }

    private struct StubGitAnalyzer: GitAnalysisProviding {
        func analyze(_ request: AnalysisRequest) async throws -> GitAnalysis {
            GitAnalysis(changedFiles: [ChangedFile(path: "Sources/App.swift", kind: .modified)])
        }
    }

    private struct StubSwiftAnalyzer: SwiftAnalysisProviding {
        func analyze(_ request: AnalysisRequest, gitAnalysis: GitAnalysis) async throws -> SwiftAnalysis {
            SwiftAnalysis()
        }
    }

    private struct StubDependencyAnalyzer: DependencyAnalysisProviding {
        func analyze(
            _ request: AnalysisRequest,
            gitAnalysis: GitAnalysis,
            swiftAnalysis: SwiftAnalysis
        ) async throws -> DependencyAnalysis {
            DependencyAnalysis()
        }
    }
}
