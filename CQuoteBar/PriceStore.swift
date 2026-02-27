import Foundation

struct QuoteSnapshot: Equatable {
    let bitcoinUSD: Double
    let ethereumUSD: Double
    let updatedAt: Date
}

final class PriceStore {
    private let session: URLSession
    private let endpoint = URL(string: "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum&vs_currencies=usd")!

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
        let payload = try JSONDecoder().decode(CoinGeckoResponse.self, from: data)
        return QuoteSnapshot(
            bitcoinUSD: payload.bitcoin.usd,
            ethereumUSD: payload.ethereum.usd,
            updatedAt: updatedAt
        )
    }
}

private enum PriceError: LocalizedError {
    case invalidResponse
    case unsuccessfulStatus(Int)
    case emptyBody

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Price service returned an invalid response."
        case let .unsuccessfulStatus(code):
            return "Price service returned status \(code)."
        case .emptyBody:
            return "Price service returned an empty response."
        }
    }
}

private struct CoinGeckoResponse: Decodable {
    let bitcoin: AssetValue
    let ethereum: AssetValue

    struct AssetValue: Decodable {
        let usd: Double
    }
}
