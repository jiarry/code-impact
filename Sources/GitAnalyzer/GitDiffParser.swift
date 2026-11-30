import Core
import Foundation

struct ParsedGitDiffEntry: Sendable, Equatable {
    var file: ChangedFile
}

struct GitDiffParser: Sendable {
    func parseNameStatus(_ data: Data) throws -> [ParsedGitDiffEntry] {
        let fields = data.split(separator: 0, omittingEmptySubsequences: false)
        var entries: [ParsedGitDiffEntry] = []
        var index = 0

        while index < fields.count {
            if fields[index].isEmpty {
                break
            }
            let statusText = try string(from: Data(fields[index]))
            index += 1
            guard index < fields.count else { throw GitAnalyzerError.malformedDiffOutput }

            let status = statusText.first
            switch status {
            case "R", "C":
                let previousPath = try string(from: Data(fields[index]))
                index += 1
                guard index < fields.count else { throw GitAnalyzerError.malformedDiffOutput }
                let path = try string(from: Data(fields[index]))
                index += 1
                let kind: FileChangeKind = status == "R" ? .renamed : .added
                entries.append(ParsedGitDiffEntry(file: ChangedFile(
                    path: path,
                    kind: kind,
                    previousPath: previousPath
                )))
            default:
                let path = try string(from: Data(fields[index]))
                index += 1
                entries.append(ParsedGitDiffEntry(file: ChangedFile(
                    path: path,
                    kind: fileChangeKind(for: status)
                )))
            }
        }

        return entries
    }

    func parseChangedLineRanges(_ data: Data) throws -> [ChangedLineRange] {
        let patch = try string(from: data)
        return patch.split(separator: "\n", omittingEmptySubsequences: false).compactMap { line in
            guard line.hasPrefix("@@") else { return nil }
            let components = line.split(separator: " ")
            guard let newComponent = components.first(where: { $0.hasPrefix("+") }),
                  newComponent != "+" else {
                return nil
            }

            let newRange = parseHunkCoordinate(newComponent.dropFirst())
            guard newRange.count > 0 else { return nil }
            return ChangedLineRange(
                startLine: newRange.start,
                endLine: newRange.start + newRange.count - 1
            )
        }
    }

    private func fileChangeKind(for status: Character?) -> FileChangeKind {
        switch status {
        case "A": .added
        case "M", "T": .modified
        case "D": .deleted
        case "R": .renamed
        default: .other
        }
    }

    private func parseHunkCoordinate(_ coordinate: Substring) -> (start: Int, count: Int) {
        let parts = coordinate.split(separator: ",", maxSplits: 1).map(String.init)
        guard let start = Int(parts[0]) else { return (0, 0) }
        let count = parts.count == 2 ? Int(parts[1]) ?? 0 : 1
        return (start, count)
    }

    private func string(from data: Data) throws -> String {
        guard let value = String(data: data, encoding: .utf8) else {
            throw GitAnalyzerError.malformedDiffOutput
        }
        return value
    }
}
