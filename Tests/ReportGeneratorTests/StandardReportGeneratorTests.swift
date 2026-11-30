import Foundation
import Testing
import Core
@testable import ReportGenerator

struct StandardReportGeneratorTests {
    @Test func createsTextReport() throws {
        let report = try StandardReportGenerator().generate(from: emptyResult(), format: .text)

        #expect(report.contents.contains("Changed files: 0"))
    }

    @Test func createsValidJSONReport() throws {
        let report = try StandardReportGenerator().generate(from: emptyResult(), format: .json)
        let data = try #require(report.contents.data(using: .utf8))
        _ = try JSONDecoder().decode(AnalysisResult.self, from: data)
    }

    @Test func createsMarkdownReport() throws {
        let report = try StandardReportGenerator().generate(from: emptyResult(), format: .markdown)

        #expect(report.contents.contains("# SwiftImpact Analysis"))
        #expect(report.contents.contains("**Changed files:** 0"))
    }

    private func emptyResult() -> AnalysisResult {
        AnalysisResult(
            git: GitAnalysis(),
            swift: SwiftAnalysis(),
            dependencies: DependencyAnalysis()
        )
    }
}
