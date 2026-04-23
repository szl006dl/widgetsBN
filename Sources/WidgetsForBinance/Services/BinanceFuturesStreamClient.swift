import Foundation

struct BinancePriceEvent: Sendable {
    let symbol: String
    let markPrice: Decimal
    let eventTime: Date
}

actor BinanceFuturesStreamClient {
    private let reconnectPolicy: BinanceStreamReconnectPolicy
    private var websocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private var desiredSymbols: [String] = []
    private var onEvent: (@Sendable (BinancePriceEvent) -> Void)?
    private var onStateChange: (@Sendable (ExtraBarConnectionState) -> Void)?
    private var reconnectTask: Task<Void, Never>?
    private var receiveTask: Task<Void, Never>?
    private var reconnectAttempt = 0
    private var connectionID = UUID()
    private var hasReportedLive = false

    init(reconnectPolicy: BinanceStreamReconnectPolicy = .default) {
        self.reconnectPolicy = reconnectPolicy
    }

    func connect(
        symbols: [String],
        onEvent: @escaping @Sendable (BinancePriceEvent) -> Void,
        onStateChange: @escaping @Sendable (ExtraBarConnectionState) -> Void
    ) {
        let normalized = Array(
            Set(
                symbols
                    .map { $0.lowercased() }
                    .filter { !$0.isEmpty }
            )
        )
        .sorted()

        cancelReconnect()
        tearDownCurrentConnection()
        self.onEvent = onEvent
        self.onStateChange = onStateChange
        desiredSymbols = normalized
        reconnectAttempt = 0
        hasReportedLive = false

        guard !normalized.isEmpty else {
            onStateChange(.disconnected)
            return
        }

        openConnection()
    }

    func disconnect() {
        cancelReconnect()
        desiredSymbols = []
        onEvent = nil
        onStateChange = nil
        reconnectAttempt = 0
        hasReportedLive = false
        tearDownCurrentConnection()
    }

    private func openConnection() {
        guard !desiredSymbols.isEmpty else {
            onStateChange?(.disconnected)
            return
        }

        let streamPath = desiredSymbols
            .map { "\($0)@markPrice@1s" }
            .joined(separator: "/")

        guard let url = URL(string: "wss://fstream.binance.com/stream?streams=\(streamPath)") else {
            onStateChange?(.failed("WebSocket URL 无效，当前无法建立连接。"))
            return
        }

        let session = URLSession(configuration: .default)
        let task = session.webSocketTask(with: url)
        let currentConnectionID = UUID()
        urlSession = session
        websocketTask = task
        connectionID = currentConnectionID
        hasReportedLive = false

        onStateChange?(.connecting)
        task.resume()

        let capturedID = currentConnectionID
        receiveTask = Task { [weak self] in
            await self?.receiveLoop(connectionID: capturedID)
        }
    }

    private func receiveLoop(connectionID: UUID) async {
        guard let wsTask = websocketTask else { return }

        while !Task.isCancelled && self.connectionID == connectionID {
            do {
                let message = try await wsTask.receive()
                guard self.connectionID == connectionID else { return }
                if let event = Self.decodeEvent(from: message) {
                    markConnectionHealthy()
                    reportLiveIfNeeded()
                    onEvent?(event)
                }
            } catch {
                guard self.connectionID == connectionID else { return }
                handleFailure()
                return
            }
        }
    }

    private func handleFailure() {
        guard !desiredSymbols.isEmpty else { return }

        tearDownCurrentConnection()
        let delay = reconnectPolicy.delay(forAttempt: reconnectAttempt)
        reconnectAttempt += 1
        onStateChange?(.failed(Self.humanReadableConnectionError(retryDelay: delay)))
        scheduleReconnect(after: delay)
    }

    private func scheduleReconnect(after delay: TimeInterval) {
        cancelReconnect()
        reconnectTask = Task { [weak self] in
            let nanoseconds = UInt64(delay * 1_000_000_000)
            try? await Task.sleep(nanoseconds: nanoseconds)
            guard !Task.isCancelled else { return }
            await self?.openConnection()
        }
    }

    private func cancelReconnect() {
        reconnectTask?.cancel()
        reconnectTask = nil
    }

    private func tearDownCurrentConnection() {
        connectionID = UUID()
        receiveTask?.cancel()
        receiveTask = nil
        websocketTask?.cancel(with: .goingAway, reason: nil)
        websocketTask = nil
        urlSession?.invalidateAndCancel()
        urlSession = nil
    }

    private func markConnectionHealthy() {
        reconnectAttempt = 0
    }

    private func reportLiveIfNeeded() {
        guard !hasReportedLive else { return }
        hasReportedLive = true
        onStateChange?(.live)
    }

    private static func humanReadableConnectionError() -> String {
        "与 Binance 的安全连接失败。最常见原因是 VPN、代理、抓包工具或系统网络过滤拦截了 TLS 连接。请先关闭相关代理后再试。"
    }

    private static func humanReadableConnectionError(retryDelay: TimeInterval) -> String {
        let delayText = retryDelay < 1 ? "稍后" : "\(Int(retryDelay.rounded())) 秒后"
        return "\(humanReadableConnectionError()) 系统会在 \(delayText) 自动重连。"
    }

    private static func decodeEvent(from message: URLSessionWebSocketTask.Message) -> BinancePriceEvent? {
        switch message {
        case .data(let data):
            decodeEvent(from: data)
        case .string(let string):
            decodeEvent(from: string)
        @unknown default:
            nil
        }
    }

    private static let jsonDecoder = JSONDecoder()

    private static func decodeEvent(from payload: Data) -> BinancePriceEvent? {
        try? jsonDecoder.decode(CombinedMarkPriceEvent.self, from: payload).priceEvent
    }

    private static func decodeEvent(from payload: String) -> BinancePriceEvent? {
        guard let data = payload.data(using: .utf8) else { return nil }
        return decodeEvent(from: data)
    }
}

struct BinanceStreamReconnectPolicy: Sendable {
    let initialDelay: TimeInterval
    let maximumDelay: TimeInterval
    let multiplier: Double

    static let `default` = BinanceStreamReconnectPolicy(
        initialDelay: 1,
        maximumDelay: 30,
        multiplier: 2
    )

    func delay(forAttempt attempt: Int) -> TimeInterval {
        guard attempt > 0 else { return initialDelay }
        let delay = initialDelay * pow(multiplier, Double(attempt))
        return min(delay, maximumDelay)
    }
}

private struct CombinedMarkPriceEvent: Decodable {
    let data: MarkPricePayload

    var priceEvent: BinancePriceEvent? {
        guard let price = Decimal(string: data.markPrice) else { return nil }
        return BinancePriceEvent(
            symbol: data.symbol.uppercased(),
            markPrice: price,
            eventTime: Date(timeIntervalSince1970: TimeInterval(data.eventTime) / 1_000)
        )
    }
}

private struct MarkPricePayload: Decodable {
    let eventTime: Int64
    let symbol: String
    let markPrice: String

    enum CodingKeys: String, CodingKey {
        case eventTime = "E"
        case symbol = "s"
        case markPrice = "p"
    }
}
