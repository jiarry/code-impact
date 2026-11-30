# SwiftImpact

SwiftImpact is a macOS command-line developer tool for analyzing code changes in Swift and iOS projects. This repository currently provides an extensible architecture and placeholder implementations, not a complete code-analysis engine.

## Architecture

```text
CLI
 ├── Core (models, protocols, orchestration)
 ├── GitAnalyzer
 ├── SwiftAnalyzer
 ├── DependencyAnalyzer
 ├── AIAnalyzer (optional providers)
 └── ReportGenerator
```

- **CLI** parses commands with Swift Argument Parser and composes concrete services.
- **Core** owns shared models, analysis contracts, and `ImpactAnalysisEngine`.
- **GitAnalyzer** will inspect revisions and changed files without modifying the analyzed repository.
- **SwiftAnalyzer** will use SwiftSyntax to identify Swift declarations and relationships.
- **DependencyAnalyzer** will combine Git and Swift data to identify affected modules.
- **AIAnalyzer** defines pluggable providers. AI is optional; the core engine works without it.
- **ReportGenerator** converts analysis results into text or JSON.

Analyzer modules depend only on `Core`, making their implementations independently testable and replaceable. `AnalysisRequest` includes an incremental cursor field, and `GitAnalysis` can return the next cursor; persistence of incremental state is reserved for a future implementation.

## Current Scope

The analyzers currently return empty, deterministic results. No Git commands, SwiftSyntax parsing, IndexStoreDB integration, SQLite persistence, or AI network calls are performed yet. SwiftImpact does not modify files in analyzed projects.

## Requirements

- macOS 13 or newer
- Swift 6.0 or newer

## Usage

```sh
swift run swift-impact .
swift run swift-impact . --base main --target HEAD --format json
swift run swift-impact . --cursor <previous-cursor>
```

## Development

```sh
swift build
swift test
```

Each core module has a corresponding Swift Testing target. Replace placeholder implementations behind the protocols as functionality is added.

## Future Integrations

- Git revision and diff inspection
- SwiftSyntax parsing
- IndexStoreDB symbol relationships
- SQLite incremental-analysis storage
- Additional AI providers

## License

Add the project's chosen open-source license before publication.
