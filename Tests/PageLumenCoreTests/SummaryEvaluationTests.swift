import XCTest
@testable import PageLumenCore

final class SummaryEvaluationTests: XCTestCase {
    private func block(id: UUID = UUID(), text: String = "Source paragraph") -> TextBlock {
        TextBlock(
            id: id,
            pageNumber: 1,
            type: .paragraph,
            text: text,
            bounds: BoundingBox(x: 0, y: 0, width: 100, height: 20),
            confidence: 0.95
        )
    }

    private func document(blocks: [TextBlock], warning: String? = nil) -> ReaderDocument {
        ReaderDocument(
            title: "Evaluation fixture",
            sourceType: .pdf,
            pages: [
                ReaderPage(
                    pageNumber: 1,
                    size: PageSize(width: 612, height: 792),
                    blocks: blocks,
                    warning: warning
                )
            ]
        )
    }

    func testAllCitationsValidPassesWithoutWarning() {
        let source = block()
        let summary = GroundedSummary(
            text: "Summary",
            citations: [SummaryCitation(pageNumber: 1, blockID: source.id, excerpt: "Source")],
            groundingWarning: nil
        )

        let evaluation = SummaryEvaluator.evaluate(summary, against: document(blocks: [source]))

        XCTAssertEqual(evaluation.citationCoverage, 1)
        XCTAssertTrue(evaluation.hasGroundingWarningWhenNeeded)
        XCTAssertTrue(evaluation.passed)
    }

    func testCitationToMissingBlockReducesCoverageAndFailsClosed() {
        let source = block()
        let summary = GroundedSummary(
            text: "Summary",
            citations: [
                SummaryCitation(pageNumber: 1, blockID: source.id, excerpt: "Source"),
                SummaryCitation(pageNumber: 1, blockID: UUID(), excerpt: "Invented")
            ],
            groundingWarning: nil
        )

        let evaluation = SummaryEvaluator.evaluate(summary, against: document(blocks: [source]))

        XCTAssertEqual(evaluation.citationCoverage, 0.5, accuracy: 0.0001)
        XCTAssertTrue(evaluation.hasGroundingWarningWhenNeeded)
        XCTAssertFalse(evaluation.passed)
    }

    func testEmptyCitationsRequireGroundingWarningAndCannotPass() {
        let source = block()
        let document = document(blocks: [source])
        let unwarned = GroundedSummary(text: "Summary", citations: [], groundingWarning: nil)
        let warned = GroundedSummary(text: "Summary", citations: [], groundingWarning: "No source citations")

        let unwarnedEvaluation = SummaryEvaluator.evaluate(unwarned, against: document)
        XCTAssertEqual(unwarnedEvaluation.citationCoverage, 0)
        XCTAssertFalse(unwarnedEvaluation.hasGroundingWarningWhenNeeded)
        XCTAssertFalse(unwarnedEvaluation.passed)

        let warnedEvaluation = SummaryEvaluator.evaluate(warned, against: document)
        XCTAssertEqual(warnedEvaluation.citationCoverage, 0)
        XCTAssertTrue(warnedEvaluation.hasGroundingWarningWhenNeeded)
        XCTAssertFalse(warnedEvaluation.passed)
    }

    func testPageWarningRequiresGroundingWarning() {
        let source = block()
        let document = document(blocks: [source], warning: "OCR confidence is limited")
        let citation = SummaryCitation(pageNumber: 1, blockID: source.id, excerpt: "Source")
        let unwarned = GroundedSummary(text: "Summary", citations: [citation], groundingWarning: nil)
        let warned = GroundedSummary(text: "Summary", citations: [citation], groundingWarning: "Low OCR confidence")

        let unwarnedEvaluation = SummaryEvaluator.evaluate(unwarned, against: document)
        XCTAssertEqual(unwarnedEvaluation.citationCoverage, 1)
        XCTAssertFalse(unwarnedEvaluation.hasGroundingWarningWhenNeeded)
        XCTAssertFalse(unwarnedEvaluation.passed)

        let warnedEvaluation = SummaryEvaluator.evaluate(warned, against: document)
        XCTAssertTrue(warnedEvaluation.hasGroundingWarningWhenNeeded)
        XCTAssertTrue(warnedEvaluation.passed)
    }

    func testEvaluationRoundTripsThroughCodable() throws {
        let evaluation = SummaryEvaluation(
            citationCoverage: 0.75,
            hasGroundingWarningWhenNeeded: false,
            passed: false
        )

        let data = try JSONEncoder().encode(evaluation)
        let decoded = try JSONDecoder().decode(SummaryEvaluation.self, from: data)

        XCTAssertEqual(decoded, evaluation)
    }
}
