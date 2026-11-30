import Foundation

struct GitCommandOutput: Sendable, Equatable {
    var status: Int32
    var standardOutput: Data
    var standardError: Data
}

struct GitCommandRunner: Sendable {
    func run(_ arguments: [String], at projectURL: URL) async throws -> GitCommandOutput {
        try await Task.detached {
            try Self.execute(arguments, at: projectURL, standardInput: nil)
        }.value
    }

    func run(_ arguments: [String], at projectURL: URL, standardInput: Data) async throws -> GitCommandOutput {
        try await Task.detached {
            try Self.execute(arguments, at: projectURL, standardInput: standardInput)
        }.value
    }

    private static func execute(
        _ arguments: [String],
        at projectURL: URL,
        standardInput: Data?
    ) throws -> GitCommandOutput {
        let directory = FileManager.default.temporaryDirectory
        let identifier = UUID().uuidString
        let stdoutURL = directory.appendingPathComponent("swift-impact-\(identifier).stdout")
        let stderrURL = directory.appendingPathComponent("swift-impact-\(identifier).stderr")

        try Data().write(to: stdoutURL)
        try Data().write(to: stderrURL)
        defer {
            try? FileManager.default.removeItem(at: stdoutURL)
            try? FileManager.default.removeItem(at: stderrURL)
        }

        let stdout = try FileHandle(forWritingTo: stdoutURL)
        let stderr = try FileHandle(forWritingTo: stderrURL)
        defer {
            try? stdout.close()
            try? stderr.close()
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["-C", projectURL.path] + arguments
        process.standardOutput = stdout
        process.standardError = stderr
        process.environment = ProcessInfo.processInfo.environment.merging([
            "GIT_OPTIONAL_LOCKS": "0",
            "LC_ALL": "C",
        ]) { _, new in new }

        let stdinPipe = standardInput.map { _ in Pipe() }
        if let stdinPipe {
            process.standardInput = stdinPipe
        }

        try process.run()
        if let standardInput, let stdinPipe {
            try stdinPipe.fileHandleForWriting.write(contentsOf: standardInput)
            try stdinPipe.fileHandleForWriting.close()
        }
        process.waitUntilExit()
        try stdout.synchronize()
        try stderr.synchronize()

        return GitCommandOutput(
            status: process.terminationStatus,
            standardOutput: try Data(contentsOf: stdoutURL),
            standardError: try Data(contentsOf: stderrURL)
        )
    }
}
