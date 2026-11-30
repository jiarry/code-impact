import Core
import Foundation

public struct StandardReportGenerator: ReportGenerating {
    public init() {}

    public func generate(from result: AnalysisResult, format: ReportFormat) throws -> GeneratedReport {
        switch format {
        case .text:
            let affected = result.dependencies.affectedModules
            let lines = [
                "SwiftImpact Analysis",
                "Changed files: \(result.git.changedFiles.count)",
                "Declarations: \(result.swift.declarations.count)",
                "Affected modules: \(affected.count)",
                "AI insights: \(result.aiInsights.count)",
            ]
            return GeneratedReport(format: format, contents: lines.joined(separator: "\n"))
        case .markdown:
            let lines = [
                "# SwiftImpact Analysis",
                "- **Changed files:** \(result.git.changedFiles.count)",
                "- **Declarations:** \(result.swift.declarations.count)",
                "- **Affected modules:** \(result.dependencies.affectedModules.count)",
                "- **AI insights:** \(result.aiInsights.count)",
            ]
            return GeneratedReport(format: format, contents: lines.joined(separator: "\n"))
        case .json:
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(result)
            guard let contents = String(data: data, encoding: .utf8) else {
                throw ReportGenerationError.invalidUTF8
            }
            return GeneratedReport(format: format, contents: contents)
        }
    }
}

public enum ReportGenerationError: Error {
    case invalidUTF8
}
