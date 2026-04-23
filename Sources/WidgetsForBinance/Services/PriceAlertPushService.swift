import Foundation

actor PriceAlertPushService {
    private let endpointPrefix = "https://api.day.app/z5hPSiKRkjZpwSnjaitTsh"

    func send(symbol: String, currentPrice: String) async {
        guard let url = makeURL(symbol: symbol, currentPrice: currentPrice) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 10

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                return
            }
        } catch {
            return
        }
    }

    private func makeURL(symbol: String, currentPrice: String) -> URL? {
        let symbolPath = symbol.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? symbol
        let pricePath = currentPrice.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? currentPrice
        let warningPath = "重要警告".addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "重要警告"
        let urlString = "\(endpointPrefix)/\(symbolPath)/\(pricePath)/\(warningPath)?level=critical&volume=5"
        return URL(string: urlString)
    }
}
