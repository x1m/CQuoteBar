import Foundation

enum QuoteFormatter {
    private static let formatLocale = Locale(identifier: "en_US_POSIX")

    static func statusTitle(bitcoinUSD: Double?, ethereumUSD: Double?) -> String {
        guard let bitcoinUSD, let ethereumUSD else {
            return "₿ --  Ξ --"
        }

        return "₿ \(wholePrice(bitcoinUSD))  Ξ \(wholePrice(ethereumUSD))"
    }

    static func wholePrice(_ price: Double) -> String {
        return String(format: "%.0f", locale: formatLocale, price)
    }
}
