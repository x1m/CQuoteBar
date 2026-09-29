import XCTest
@testable import CQuoteBar

final class PriceStoreTests: XCTestCase {
    func testSnapshotDecodesKrakenLastTradePrices() throws {
        let data = Data(#"{"error":[],"result":{"XETHZUSD":{"c":["2731.84000","0.5"],"a":["2732.00","1","1"]},"XXBTZUSD":{"c":["98412.37000","0.01"],"b":["98410.00","1","1"]}}}"#.utf8)
        let updatedAt = Date(timeIntervalSince1970: 1_700_000_000)

        let snapshot = try PriceStore.snapshot(from: data, at: updatedAt)

        XCTAssertEqual(
            snapshot,
            QuoteSnapshot(
                bitcoinUSD: 98_412.37,
                ethereumUSD: 2_731.84,
                updatedAt: updatedAt
            )
        )
    }

    func testSnapshotThrowsWhenPayloadIsMissingEthereum() {
        let data = Data(#"{"error":[],"result":{"XXBTZUSD":{"c":["98412.37","0.01"]}}}"#.utf8)

        XCTAssertThrowsError(try PriceStore.snapshot(from: data))
    }

    func testSnapshotReportsKrakenErrorWithoutResult() {
        let data = Data(#"{"error":["EAPI:Rate limit exceeded"]}"#.utf8)

        XCTAssertThrowsError(try PriceStore.snapshot(from: data)) { error in
            XCTAssertEqual(error.localizedDescription, "Kraken: EAPI:Rate limit exceeded")
        }
    }

    func testSnapshotRejectsMissingResult() {
        XCTAssertThrowsError(try PriceStore.snapshot(from: Data(#"{"error":[]}"#.utf8)))
    }

    func testSnapshotRejectsEmptyLastTradeArray() {
        let data = Data(#"{"error":[],"result":{"XXBTZUSD":{"c":[]},"XETHZUSD":{"c":["2731.84","0.5"]}}}"#.utf8)

        XCTAssertThrowsError(try PriceStore.snapshot(from: data))
    }

    func testSnapshotRejectsInvalidPrices() {
        for value in ["invalid", "NaN", "Infinity", "0", "-1"] {
            let data = Data("{\"error\":[],\"result\":{\"XXBTZUSD\":{\"c\":[\"\(value)\"]},\"XETHZUSD\":{\"c\":[\"2731.84\"]}}}".utf8)
            XCTAssertThrowsError(try PriceStore.snapshot(from: data), "Accepted invalid price: \(value)")
        }
    }

    func testSnapshotRejectsHTMLResponse() {
        XCTAssertThrowsError(try PriceStore.snapshot(from: Data("<html>Request blocked</html>".utf8)))
    }
}
