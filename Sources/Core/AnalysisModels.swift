import Foundation

public struct AnalysisRequest: Sendable, Equatable {
    public var projectURL: URL
    public var baseRevision: String?
    public var targetRevision: String?
    public var incrementalCursor: String?

    public init(
        projectURL: URL,
        baseRevision: String? = nil,
        targetRevision: String? = nil,
        incrementalCursor: String? = nil
    ) {
        self.projectURL = projectURL
        self.baseRevision = baseRevision
        self.targetRevision = targetRevision
        self.incrementalCursor = incrementalCursor
    }
}

public enum FileChangeKind: String, Sendable, Codable {
    case added
    case modified
    case deleted
    case renamed
    case other
}

public struct ChangedLineRange: Sendable, Equatable, Codable {
    public var startLine: Int
    public var endLine: Int

    public init(startLine: Int, endLine: Int) {
        self.startLine = startLine
        self.endLine = endLine
    }
}

public struct ChangedFile: Sendable, Equatable, Codable, Identifiable {
    public var id: String { path }
    public var path: String
    public var kind: FileChangeKind
    public var previousPath: String?
    public var changedLineRanges: [ChangedLineRange]

    public init(
        path: String,
        kind: FileChangeKind,
        previousPath: String? = nil,
        changedLineRanges: [ChangedLineRange] = []
    ) {
        self.path = path
        self.kind = kind
        self.previousPath = previousPath
        self.changedLineRanges = changedLineRanges
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.path = try container.decode(String.self, forKey: .path)
        self.kind = try container.decode(FileChangeKind.self, forKey: .kind)
        self.previousPath = try container.decodeIfPresent(String.self, forKey: .previousPath)
        self.changedLineRanges = try container.decodeIfPresent([ChangedLineRange].self, forKey: .changedLineRanges) ?? []
    }
}

public struct GitAnalysis: Sendable, Equatable, Codable {
    public var changedFiles: [ChangedFile]
    public var nextIncrementalCursor: String?

    public init(changedFiles: [ChangedFile] = [], nextIncrementalCursor: String? = nil) {
        self.changedFiles = changedFiles
        self.nextIncrementalCursor = nextIncrementalCursor
    }
}

public enum SwiftDeclarationKind: String, Sendable, Codable {
    case type
    case function
    case variable
    case other
}

public struct SwiftDeclaration: Sendable, Equatable, Codable {
    public var name: String
    public var qualifiedName: String
    public var kind: SwiftDeclarationKind
    public var filePath: String
    public var startLine: Int?
    public var endLine: Int?
    public var signature: String?
    public var parentName: String?

    public init(
        name: String,
        qualifiedName: String? = nil,
        kind: SwiftDeclarationKind,
        filePath: String,
        startLine: Int? = nil,
        endLine: Int? = nil,
        signature: String? = nil,
        parentName: String? = nil
    ) {
        self.name = name
        self.qualifiedName = qualifiedName ?? name
        self.kind = kind
        self.filePath = filePath
        self.startLine = startLine
        self.endLine = endLine
        self.signature = signature
        self.parentName = parentName
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decode(String.self, forKey: .name)
        self.qualifiedName = try container.decodeIfPresent(String.self, forKey: .qualifiedName) ?? self.name
        self.kind = try container.decode(SwiftDeclarationKind.self, forKey: .kind)
        self.filePath = try container.decode(String.self, forKey: .filePath)
        self.startLine = try container.decodeIfPresent(Int.self, forKey: .startLine)
        self.endLine = try container.decodeIfPresent(Int.self, forKey: .endLine)
        self.signature = try container.decodeIfPresent(String.self, forKey: .signature)
        self.parentName = try container.decodeIfPresent(String.self, forKey: .parentName)
    }
}

public struct SwiftAnalysis: Sendable, Equatable, Codable {
    public var declarations: [SwiftDeclaration]

    public init(declarations: [SwiftDeclaration] = []) {
        self.declarations = declarations
    }
}

public enum DependencyKind: String, Sendable, Codable, CaseIterable {
    case functionCall
    case typeReference
    case propertyAccess
    case inheritance
    case protocolConformance
    case `extension`
    case `import`
}

public struct DependencyEdge: Sendable, Equatable, Codable {
    public var source: String
    public var target: String
    public var kind: DependencyKind

    public init(source: String, target: String, kind: DependencyKind = .typeReference) {
        self.source = source
        self.target = target
        self.kind = kind
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.source = try container.decode(String.self, forKey: .source)
        self.target = try container.decode(String.self, forKey: .target)
        self.kind = try container.decodeIfPresent(DependencyKind.self, forKey: .kind) ?? .typeReference
    }
}

public struct AffectedModule: Sendable, Equatable, Codable {
    public var name: String
    public var reason: String

    public init(name: String, reason: String) {
        self.name = name
        self.reason = reason
    }
}

public struct DependencyAnalysis: Sendable, Equatable, Codable {
    public var edges: [DependencyEdge]
    public var affectedModules: [AffectedModule]

    public init(edges: [DependencyEdge] = [], affectedModules: [AffectedModule] = []) {
        self.edges = edges
        self.affectedModules = affectedModules
    }
}

public struct AIInsight: Sendable, Equatable, Codable {
    public var provider: String
    public var summary: String

    public init(provider: String, summary: String) {
        self.provider = provider
        self.summary = summary
    }
}

public struct AnalysisResult: Sendable, Equatable, Codable {
    public var git: GitAnalysis
    public var swift: SwiftAnalysis
    public var dependencies: DependencyAnalysis
    public var aiInsights: [AIInsight]

    public init(
        git: GitAnalysis,
        swift: SwiftAnalysis,
        dependencies: DependencyAnalysis,
        aiInsights: [AIInsight] = []
    ) {
        self.git = git
        self.swift = swift
        self.dependencies = dependencies
        self.aiInsights = aiInsights
    }
}
