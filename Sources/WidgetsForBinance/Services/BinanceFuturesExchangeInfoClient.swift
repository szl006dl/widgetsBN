import Foundation

actor BinanceFuturesExchangeInfoClient {
    func fetchUSDTPerpetualSymbols() async throws -> [String] {
        guard let url = URL(string: "https://fapi.binance.com/fapi/v1/exchangeInfo") else {
            throw BinanceExchangeInfoError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw BinanceExchangeInfoError.invalidResponse
        }

        let payload = try JSONDecoder().decode(BinanceExchangeInfoPayload.self, from: data)

        return payload.symbols
            .filter { $0.contractType == "PERPETUAL" && $0.quoteAsset == "USDT" && $0.status == "TRADING" }
            .map(\.symbol)
            .sorted { lhs, rhs in
                lhs.localizedStandardCompare(rhs) == .orderedAscending
            }
    }
}

enum BinanceExchangeInfoError: LocalizedError {
    case invalidURL
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "Binance 合约目录地址无效。"
        case .invalidResponse:
            "Binance 合约目录返回异常。"
        }
    }
}

private struct BinanceExchangeInfoPayload: Decodable {
    let symbols: [BinanceExchangeInfoSymbol]
}

private struct BinanceExchangeInfoSymbol: Decodable {
    let symbol: String
    let status: String
    let contractType: String
    let quoteAsset: String
}
