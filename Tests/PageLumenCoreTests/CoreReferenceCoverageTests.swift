import Foundation
import XCTest

/// Guards the audit expectation that every PageLumenCore source file is
/// exercised by at least one test file. A file counts as referenced when a
/// test mentions its filename stem or any type declared in it.
final class CoreReferenceCoverageTests: XCTestCase {
    func testEveryCoreSourceFileIsReferencedByAtLeastOneTest() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let coreDirectory = root.appendingPathComponent("Sources/PageLumenCore", isDirectory: true)
        let testsDirectory = root.appendingPathComponent("Tests", isDirectory: true)

        let testSources = try swiftSources(in: testsDirectory)
            .map { try String(contentsOf: $0, encoding: .utf8) }
            .joined(separator: "\n")
        let coreFiles = try swiftSources(in: coreDirectory)
        XCTAssertFalse(coreFiles.isEmpty)

        var unreferenced: [String] = []
        for file in coreFiles {
            let stem = file.deletingPathExtension().lastPathComponent
            let source = try String(contentsOf: file, encoding: .utf8)
            let names = declaredTypeNames(in: source)
            let referenced = testSources.contains(stem) || names.contains { testSources.contains($0) }
            if !referenced {
                unreferenced.append(stem)
            }
        }

        XCTAssertTrue(
            unreferenced.isEmpty,
            "Add a test referencing: \(unreferenced.sorted().joined(separator: ", "))"
        )
    }

    private func swiftSources(in directory: URL) throws -> [URL] {
        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }
        var files: [URL] = []
        for case let url as URL in enumerator where url.pathExtension == "swift" {
            if url.pathComponents.contains("__Snapshots__") { continue }
            files.append(url)
        }
        return files.sorted { $0.path < $1.path }
    }

    private func declaredTypeNames(in source: String) -> [String] {
        let pattern = #"\b(?:struct|enum|class|protocol|actor|typealias)\s+([A-Z][A-Za-z0-9_]*)"#
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(source.startIndex..., in: source)
        return regex?.matches(in: source, range: range).compactMap { match in
            Range(match.range(at: 1), in: source).map { String(source[$0]) }
        } ?? []
    }
}
