import Foundation
import Testing
import Core
@testable import GitAnalyzer

struct GitCommandAnalyzerTests {
    @Test func detectsAddedModifiedAndDeletedFiles() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        try repository.commit(files: [
            "modified.swift": "line one\nline two\n",
            "deleted.swift": "remove me\n",
        ])
        try repository.write("let added = true\n", to: "added.swift")
        try repository.write("line one\nline changed\n", to: "modified.swift")
        try repository.removeFile("deleted.swift")
        let commit = try repository.commit(message: "changes")

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url, targetRevision: commit)
        )
        let files = Dictionary(uniqueKeysWithValues: result.changedFiles.map { ($0.path, $0) })

        #expect(files["added.swift"]?.kind == .added)
        #expect(files["modified.swift"]?.kind == .modified)
        #expect(files["deleted.swift"]?.kind == .deleted)
        #expect(files["modified.swift"]?.changedLineRanges == [ChangedLineRange(startLine: 2, endLine: 2)])
        #expect(files["deleted.swift"]?.changedLineRanges.isEmpty == true)
    }

    @Test func detectsRenamedFiles() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        try repository.commit(files: ["Old Name.swift": "let value = 1\n"])
        try repository.move("Old Name.swift", to: "New Name.swift")
        let commit = try repository.commit(message: "rename")

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url, targetRevision: commit)
        )

        #expect(result.changedFiles.count == 1)
        #expect(result.changedFiles.first?.path == "New Name.swift")
        #expect(result.changedFiles.first?.kind == .renamed)
        #expect(result.changedFiles.first?.previousPath == "Old Name.swift")
        #expect(result.changedFiles.first?.changedLineRanges.isEmpty == true)
    }

    @Test func extractsMultipleChangedLineRanges() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        let original = (1...20).map { "line \($0)\n" }.joined()
        try repository.commit(files: ["many.swift": original])
        let changed = original
            .replacingOccurrences(of: "line 3\nline 4\n", with: "changed 3\nchanged 4\n")
            .replacingOccurrences(of: "line 16\n", with: "changed 16\n")
        try repository.write(changed, to: "many.swift")
        let commit = try repository.commit(message: "multiple ranges")

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url, targetRevision: commit)
        )

        #expect(result.changedFiles.first?.changedLineRanges == [
            ChangedLineRange(startLine: 3, endLine: 4),
            ChangedLineRange(startLine: 16, endLine: 16),
        ])
    }

    @Test func pureDeletionHunkHasNoTargetRange() throws {
        let patch = Data("@@ -4,2 +3,0 @@\n-line four\n-line five\n".utf8)

        #expect(try GitDiffParser().parseChangedLineRanges(patch).isEmpty)
    }

    @Test func analyzesLatestCommitByDefault() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        try repository.commit(files: ["latest.swift": "before\n"])
        try repository.write("after\n", to: "latest.swift")
        let commit = try repository.commit(message: "latest")

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url)
        )

        #expect(result.changedFiles.first?.path == "latest.swift")
        #expect(result.changedFiles.first?.kind == .modified)
        #expect(result.nextIncrementalCursor == commit)
    }

    @Test func comparesDistinctRevisions() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        let base = try repository.commit(files: ["compare.swift": "base\n"])
        try repository.write("target\n", to: "compare.swift")
        let target = try repository.commit(message: "target")

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(
                projectURL: repository.url,
                baseRevision: base,
                targetRevision: target
            )
        )

        #expect(result.changedFiles.first?.path == "compare.swift")
        #expect(result.changedFiles.first?.kind == .modified)
    }

    @Test func supportsSpacesAndUnicodePaths() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        try repository.commit(files: ["Sources/路径/功能 file.swift": "let café = true\n"])
        try repository.write("let café = false", to: "Sources/路径/功能 file.swift")
        let commit = try repository.commit(message: "unicode change")

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url, targetRevision: commit)
        )

        #expect(result.changedFiles.first?.path == "Sources/路径/功能 file.swift")
        #expect(result.changedFiles.first?.kind == .modified)
        #expect(result.changedFiles.first?.changedLineRanges == [ChangedLineRange(startLine: 1, endLine: 1)])
    }

    @Test func returnsEmptyDiffForEqualRevisions() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        let commit = try repository.commit(files: ["app.swift": "let app = true\n"])

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(
                projectURL: repository.url,
                baseRevision: commit,
                targetRevision: commit
            )
        )

        #expect(result.changedFiles.isEmpty)
    }

    @Test func rejectsInvalidRevision() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        try repository.commit(files: ["app.swift": "let app = true\n"])

        await #expect(throws: GitAnalyzerError.self) {
            try await GitCommandAnalyzer().analyze(
                AnalysisRequest(projectURL: repository.url, targetRevision: "not-a-revision")
            )
        }
    }

    @Test func analyzesInitialCommitWithoutParent() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        let commit = try repository.commit(files: ["initial.swift": "let initial = true\n"])

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url, targetRevision: commit)
        )

        #expect(result.changedFiles.count == 1)
        #expect(result.changedFiles.first?.path == "initial.swift")
        #expect(result.changedFiles.first?.kind == .added)
        #expect(result.nextIncrementalCursor == commit)
    }

    @Test func rejectsBaseWithoutTarget() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        try repository.commit(files: ["app.swift": "let app = true\n"])

        await #expect(throws: GitAnalyzerError.self) {
            try await GitCommandAnalyzer().analyze(
                AnalysisRequest(projectURL: repository.url, baseRevision: "HEAD")
            )
        }
    }

    @Test func emptyRepositoryReturnsEmptyAnalysis() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url)
        )

        #expect(result.changedFiles.isEmpty)
        #expect(result.nextIncrementalCursor == nil)
    }

    @Test func supportsLiteralPathspecCharacters() async throws {
        let repository = try TestRepository()
        defer { repository.remove() }
        let path = "Sources/[Feature]/*.swift"
        try repository.commit(files: [path: "let value = 1\n"])
        try repository.write("let value = 2\n", to: path)
        let commit = try repository.commit(message: "literal path")

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url, targetRevision: commit)
        )

        #expect(result.changedFiles.count == 1)
        #expect(result.changedFiles.first?.path == path)
        #expect(result.changedFiles.first?.changedLineRanges == [
            ChangedLineRange(startLine: 1, endLine: 1),
        ])
    }

    @Test func handlesSha256InitialCommitWhenSupported() async throws {
        let repository = try TestRepository(objectFormat: "sha256")
        defer { repository.remove() }
        let commit = try repository.commit(files: ["sha256.swift": "let hash = true\n"])

        let result = try await GitCommandAnalyzer().analyze(
            AnalysisRequest(projectURL: repository.url, targetRevision: commit)
        )

        #expect(commit.count == 64)
        #expect(result.changedFiles.first?.kind == .added)
        #expect(result.nextIncrementalCursor == commit)
    }
}

private final class TestRepository: @unchecked Sendable {
    let url: URL

    init(objectFormat: String? = nil) throws {
        self.url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SwiftImpactTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        var arguments = ["init", "--quiet"]
        if let objectFormat {
            arguments += ["--object-format=\(objectFormat)"]
        }
        try run("git", arguments)
        try run("git", ["config", "user.name", "SwiftImpact Tests"])
        try run("git", ["config", "user.email", "tests@swiftimpact.invalid"])
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }

    @discardableResult
    func commit(files: [String: String], message: String = "commit") throws -> String {
        for (path, contents) in files {
            try write(contents, to: path)
        }
        try commitFiles(message)
        return try output("git", ["rev-parse", "HEAD"]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @discardableResult
    func commit(message: String) throws -> String {
        try commitFiles(message)
        return try output("git", ["rev-parse", "HEAD"]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func write(_ contents: String, to path: String) throws {
        let fileURL = url.appendingPathComponent(path)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try contents.write(to: fileURL, atomically: true, encoding: .utf8)
        try run("git", ["add", "--", path])
    }

    func removeFile(_ path: String) throws {
        try run("git", ["rm", "--", path])
    }

    func move(_ source: String, to destination: String) throws {
        try run("git", ["mv", source, destination])
    }

    private func commitFiles(_ message: String) throws {
        try run("git", ["add", "--all"])
        try run("git", ["commit", "--quiet", "-m", message])
    }

    private func run(_ executable: String, _ arguments: [String]) throws {
        _ = try output(executable, arguments)
    }

    private func output(_ executable: String, _ arguments: [String]) throws -> String {
        let process = Process()
        let stdout = Pipe()
        let stderr = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/\(executable)")
        process.arguments = ["-C", url.path] + arguments
        process.standardOutput = stdout
        process.standardError = stderr
        try process.run()
        process.waitUntilExit()
        let errorData = stderr.fileHandleForReading.readDataToEndOfFile()
        guard process.terminationStatus == 0 else {
            throw TestRepositoryError.commandFailed(
                String(data: errorData, encoding: .utf8) ?? "Unknown error"
            )
        }
        return String(decoding: stdout.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    }
}

private enum TestRepositoryError: Error {
    case commandFailed(String)
}
