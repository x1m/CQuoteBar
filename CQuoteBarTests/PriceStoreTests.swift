import XCTest
@testable import CQuoteBar

final class PriceStoreTests: XCTestCase {
    func testSnapshotDecodesCoinGeckoPayload() throws {
        let data = Data(#"{"bitcoin":{"usd":98412.37},"ethereum":{"usd":2731.84}}"#.utf8)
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
        let data = Data(#"{"bitcoin":{"usd":98412.37}}"#.utf8)

        XCTAssertThrowsError(try PriceStore.snapshot(from: data))
    }
}
