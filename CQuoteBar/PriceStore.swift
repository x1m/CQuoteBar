import Foundation

struct QuoteSnapshot: Equatable {
    let bitcoinUSD: Double
    let ethereumUSD: Double
    let updatedAt: Date
}

final class PriceStore {
    private let session: URLSession
    private let endpoint = URL(string: "https://api.kraken.com/0/public/Ticker?pair=XBTUSD,ETHUSD")!

    init(session: URLSession = .shared) {
        self.session = session
    }

    func refresh(completion: @escaping (Result<QuoteSnapshot, Error>) -> Void) {
        var request = URLRequest(url: endpoint)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("CQuoteBar/1.0", forHTTPHeaderField: "User-Agent")

        session.dataTask(with: request) { data, response, error in
            if let error {
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(PriceError.invalidResponse))
                return
            }

            guard (200 ..< 300).contains(httpResponse.statusCode) else {
                completion(.failure(PriceError.unsuccessfulStatus(httpResponse.statusCode)))
                return
            }

            guard let data else {
                completion(.failure(PriceError.emptyBody))
                return
            }

            do {
                let snapshot = try Self.snapshot(from: data, at: Date())
                completion(.success(snapshot))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }

    static func snapshot(from data: Data, at updatedAt: Date = Date()) throws -> QuoteSnapshot {
        let payload = try JSONDecoder().decode(KrakenResponse.self, from: data)
        guard payload.error.isEmpty else {
            throw PriceError.serviceError(payload.error.joined(separator: "; "))
        }
        return QuoteSnapshot(
            bitcoinUSD: try payload.price(for: "XXBTZUSD"),
            ethereumUSD: try payload.price(for: "XETHZUSD"),
            updatedAt: updatedAt
        )
    }
}

private enum PriceError: LocalizedError {
    case invalidResponse
    case unsuccessfulStatus(Int)
    case emptyBody
    case serviceError(String)
    case invalidPrice(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Price service returned an invalid response."
        case let .unsuccessfulStatus(code):
            return "Price service returned status \(code)."
        case .emptyBody:
            return "Price service returned an empty response."
        case let .serviceError(message):
            return "Kraken: \(message)"
        case let .invalidPrice(pair):
            return "Kraken returned a missing or invalid price for \(pair)."
        }
    }
}

private struct KrakenResponse: Decodable {
    let error: [String]
    let result: [String: Ticker]?

    func price(for pair: String) throws -> Double {
        guard let value = result?[pair]?.c.first,
              let price = Double(value), price.isFinite, price > 0 else {
            throw PriceError.invalidPrice(pair)
        }
        return price
    }

    struct Ticker: Decodable {
        let c: [String]
    }
}
