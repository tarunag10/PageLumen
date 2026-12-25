import Foundation
import SwiftData
import XCTest
@testable import PageLumenCore

@available(macOS 14.0, *)
final class PersistedDocumentSchemaTests: XCTestCase {
    func testSchemaVersionsAreExplicitlyOrdered() {
        XCTAssertEqual(PageLumenSchemaV1.versionIdentifier, Schema.Version(1, 0, 0))
        XCTAssertEqual(PageLumenSchemaV2.versionIdentifier, Schema.Version(2, 0, 0))
        XCTAssertEqual(PageLumenMigrationPlan.schemas.count, 2)
        XCTAssertEqual(PageLumenMigrationPlan.schemas.map { String(describing: $0) }, ["PageLumenSchemaV1", "PageLumenSchemaV2"])
    }

    func testSchemasExposePersistedDocumentModel() {
        XCTAssertEqual(PageLumenSchemaV1.models.map { String(describing: $0) }, ["PersistedDocument"])
        XCTAssertEqual(PageLumenSchemaV2.models.map { String(describing: $0) }, ["PersistedDocument"])
    }

    func testMigrationPlanDeclaresSingleStage() {
        XCTAssertEqual(PageLumenMigrationPlan.stages.count, 1)
    }

    func testV1PersistedDocumentInitialisesAllStoredFields() {
        let id = UUID()
        let createdAt = Date(timeIntervalSince1970: 100)
        let lastOpened = Date(timeIntervalSince1970: 200)
        let record = PageLumenSchemaV1.PersistedDocument(
            id: id,
            title: "Legacy recents",
            createdAt: createdAt,
            lastOpened: lastOpened,
            pageCount: 4,
            sourceType: SourceType.pdf.rawValue,
            jsonData: Data("{}".utf8)
        )

        XCTAssertEqual(record.id, id)
        XCTAssertEqual(record.title, "Legacy recents")
        XCTAssertEqual(record.createdAt, createdAt)
        XCTAssertEqual(record.lastOpened, lastOpened)
        XCTAssertEqual(record.pageCount, 4)
        XCTAssertEqual(record.sourceType, SourceType.pdf.rawValue)
        XCTAssertEqual(record.jsonData, Data("{}".utf8))
    }

    func testLegacyPayloadDecodesWhenAdditiveFieldsAreMissing() throws {
        let legacyJSON = """
        {
          "id": "\(UUID().uuidString)",
          "title": "Older document",
          "sourceType": "pdf",
          "createdAt": 0,
          "processingStatus": "complete",
          "pages": [{"id": "\(UUID().uuidString)", "pageNumber": 1, "size": {"width": 612, "height": 792}, "ocrStatus": "complete", "layoutType": "singleColumn", "blocks": [], "tables": [], "figures": []}],
          "outline": [],
          "summary": ""
        }
        """
        let document = try JSONDecoder().decode(ReaderDocument.self, from: Data(legacyJSON.utf8))

        XCTAssertEqual(document.title, "Older document")
        XCTAssertEqual(document.pageCount, 1)
        XCTAssertEqual(document.metadata, [:])
        XCTAssertNil(document.summaryProvenance)
    }
}
