import XCTest
@testable import CQuoteBar

final class QuoteFormatterTests: XCTestCase {
    func testStatusTitleUsesPlaceholdersWhenPricesMissing() {
        XCTAssertEqual(QuoteFormatter.statusTitle(bitcoinUSD: nil, ethereumUSD: nil), "₿ --  Ξ --")
    }

    func testStatusTitleUsesWholeNumberFormatting() {
        XCTAssertEqual(
            QuoteFormatter.statusTitle(bitcoinUSD: 98_412.37, ethereumUSD: 2_731.84),
            "₿ 98412  Ξ 2732"
        )
    }

    func testWholePriceRoundsToNearestInteger() {
        XCTAssertEqual(QuoteFormatter.wholePrice(999), "999")
        XCTAssertEqual(QuoteFormatter.wholePrice(1_250.4), "1250")
        XCTAssertEqual(QuoteFormatter.wholePrice(1_250_000.6), "1250001")
        XCTAssertEqual(QuoteFormatter.wholePrice(-2_600.4), "-2600")
    }
}

final class RefreshIntervalTests: XCTestCase {
    func testLoadUsesDefaultWhenMissingOrInvalid() {
        let suiteName = "RefreshIntervalTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Expected an isolated defaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        XCTAssertEqual(RefreshInterval.load(from: defaults), .thirtySeconds)

        defaults.set(42, forKey: RefreshInterval.storageKey)

        XCTAssertEqual(RefreshInterval.load(from: defaults), .thirtySeconds)
    }

    func testPersistAndLoadRoundTrip() {
        let suiteName = "RefreshIntervalTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Expected an isolated defaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        RefreshInterval.oneMinute.persist(to: defaults)

        XCTAssertEqual(RefreshInterval.load(from: defaults), .oneMinute)
    }
}
