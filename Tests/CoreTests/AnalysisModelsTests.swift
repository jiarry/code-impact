import Foundation
import Testing
@testable import Core

struct AnalysisModelsTests {
    @Test func changedLineRangeRoundTripsThroughCodable() throws {
        let range = ChangedLineRange(startLine: 10, endLine: 15)
        let decoded: ChangedLineRange = try roundTrip(range)

        #expect(decoded == range)
    }

    @Test func changedFilePreservesLineRangesAndExistingInitializer() throws {
        let range = ChangedLineRange(startLine: 4, endLine: 7)
        let changed = ChangedFile(
            path: "Sources/App.swift",
            kind: .modified,
            changedLineRanges: [range]
        )
        let compatible = ChangedFile(path: "Sources/Old.swift", kind: .added)

        #expect(changed.changedLineRanges == [range])
        #expect(compatible.changedLineRanges.isEmpty)
        #expect(try roundTrip(changed) == changed)
    }

    @Test func swiftDeclarationSupportsMetadataAndDefaults() throws {
        let declaration = SwiftDeclaration(
            name: "fetch",
            qualifiedName: "App.Repository.fetch",
            kind: .function,
            filePath: "Sources/Repository.swift",
            startLine: 12,
            endLine: 20,
            signature: "func fetch() async throws -> Item",
            parentName: "Repository"
        )
        let compatible = SwiftDeclaration(
            name: "Item",
            kind: .type,
            filePath: "Sources/Item.swift"
        )

        #expect(declaration.qualifiedName == "App.Repository.fetch")
        #expect(declaration.parentName == "Repository")
        #expect(compatible.qualifiedName == "Item")
        #expect(compatible.startLine == nil)
        #expect(try roundTrip(declaration) == declaration)
    }

    @Test func dependencyEdgeSupportsEveryDependencyKind() throws {
        #expect(Set(DependencyKind.allCases) == Set([
            .functionCall,
            .typeReference,
            .propertyAccess,
            .inheritance,
            .protocolConformance,
            .extension,
            .import,
        ]))

        let edge = DependencyEdge(source: "A.run", target: "B.fetch", kind: .functionCall)
        let compatible = DependencyEdge(source: "A", target: "B")

        #expect(edge.kind == .functionCall)
        #expect(compatible.kind == .typeReference)
        #expect(try roundTrip(edge) == edge)
    }

    @Test func reportFormatIncludesMarkdownAndExistingFormats() {
        #expect(ReportFormat.allCases == [.text, .json, .markdown])
        #expect(ReportFormat.markdown.rawValue == "markdown")
    }

    private func roundTrip<Value: Codable>(_ value: Value) throws -> Value {
        try JSONDecoder().decode(Value.self, from: JSONEncoder().encode(value))
    }
}
