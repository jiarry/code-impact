import Core
import Foundation

public struct GitCommandAnalyzer: GitAnalysisProviding {
    private let runner: GitCommandRunner
    private let parser: GitDiffParser

    public init() {
        self.runner = GitCommandRunner()
        self.parser = GitDiffParser()
    }

    init(runner: GitCommandRunner = GitCommandRunner(), parser: GitDiffParser = GitDiffParser()) {
        self.runner = runner
        self.parser = parser
    }

    /// Resolves revision inputs as follows:
    /// - No revision: analyze the latest `HEAD` commit.
    /// - Target only: analyze the target commit relative to its first parent.
    /// - Base and target: compare the two revisions directly.
    /// - Base only: rejected because there is no unambiguous target.
    /// An initial commit is compared to Git's empty tree.
    public func analyze(_ request: AnalysisRequest) async throws -> GitAnalysis {
        guard request.baseRevision == nil || request.targetRevision != nil else {
            throw GitAnalyzerError.baseRevisionRequiresTarget
        }

        if request.targetRevision == nil, request.baseRevision == nil,
           try await hasNoCommits(at: request.projectURL) {
            return GitAnalysis()
        }

        let targetName = request.targetRevision ?? "HEAD"
        let target = try await resolveRevision(targetName, at: request.projectURL)
        let base: String?
        var isInitialCommit = false

        if let requestedBase = request.baseRevision {
            base = try await resolveRevision(requestedBase, at: request.projectURL)
        } else if let parent = try await parentRevision(of: target, at: request.projectURL) {
            base = parent
        } else {
            base = nil
            isInitialCommit = true
        }

        let comparisonBase: String
        if let base {
            comparisonBase = base
        } else {
            comparisonBase = try await emptyTreeObjectID(at: request.projectURL)
        }
        var nameStatusArguments = ["diff", "--name-status", "-z", "--find-renames"]
        if let base {
            nameStatusArguments += [base, target]
        } else {
            nameStatusArguments += [comparisonBase, target]
        }
        let nameStatus = try await successfulOutput(
            nameStatusArguments,
            at: request.projectURL
        )
        let entries = try parser.parseNameStatus(nameStatus)
        var changedFiles: [ChangedFile] = []
        changedFiles.reserveCapacity(entries.count)

        for entry in entries {
            var arguments = ["--literal-pathspecs", "diff", "--unified=0", "--no-color", "--find-renames"]
            if let base {
                arguments += [base, target]
            } else if isInitialCommit {
                arguments += [comparisonBase, target]
            }
            arguments += ["--"]
            if let previousPath = entry.file.previousPath {
                arguments.append(previousPath)
            }
            arguments.append(entry.file.path)
            let patch = try await successfulOutput(arguments, at: request.projectURL)
            var file = entry.file
            file.changedLineRanges = try parser.parseChangedLineRanges(patch)
            changedFiles.append(file)
        }

        return GitAnalysis(
            changedFiles: changedFiles,
            nextIncrementalCursor: target
        )
    }

    private func resolveRevision(_ revision: String, at projectURL: URL) async throws -> String {
        let output = try await runner.run(
            ["rev-parse", "--verify", "\(revision)^{commit}"],
            at: projectURL
        )
        guard output.status == 0,
              let resolved = String(data: output.standardOutput, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !resolved.isEmpty else {
            throw GitAnalyzerError.invalidRevision(revision, message: errorMessage(output))
        }
        return resolved
    }

    private func parentRevision(of revision: String, at projectURL: URL) async throws -> String? {
        let output = try await successfulOutput(
            ["rev-list", "--parents", "-n", "1", revision],
            at: projectURL
        )
        let components = String(decoding: output, as: UTF8.self)
            .split(whereSeparator: \ .isWhitespace)
        return components.count > 1 ? String(components[1]) : nil
    }

    private func successfulOutput(_ arguments: [String], at projectURL: URL) async throws -> Data {
        let output = try await runner.run(arguments, at: projectURL)
        guard output.status == 0 else {
            throw GitAnalyzerError.commandFailed(arguments: arguments, message: errorMessage(output))
        }
        return output.standardOutput
    }

    private func errorMessage(_ output: GitCommandOutput) -> String {
        String(data: output.standardError, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "Unknown Git error"
    }

    private func hasNoCommits(at projectURL: URL) async throws -> Bool {
        let repositoryCheck = try await runner.run(
            ["rev-parse", "--is-inside-work-tree"],
            at: projectURL
        )
        guard repositoryCheck.status == 0 else {
            throw GitAnalyzerError.commandFailed(
                arguments: ["rev-parse", "--is-inside-work-tree"],
                message: errorMessage(repositoryCheck)
            )
        }

        let head = try await runner.run(
            ["rev-parse", "--verify", "HEAD^{commit}"],
            at: projectURL
        )
        return head.status != 0
    }

    private func emptyTreeObjectID(at projectURL: URL) async throws -> String {
        let output = try await runner.run(
            ["hash-object", "-t", "tree", "--stdin"],
            at: projectURL,
            standardInput: Data()
        )
        guard output.status == 0,
              let objectID = String(data: output.standardOutput, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !objectID.isEmpty else {
            throw GitAnalyzerError.commandFailed(
                arguments: ["hash-object", "-t", "tree", "--stdin"],
                message: errorMessage(output)
            )
        }
        return objectID
    }
}

public enum GitAnalyzerError: Error, Equatable, Sendable {
    case baseRevisionRequiresTarget
    case invalidRevision(String, message: String)
    case commandFailed(arguments: [String], message: String)
    case malformedDiffOutput
}
