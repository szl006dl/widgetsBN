import Foundation
import SwiftUI

@MainActor
@Observable
final class AppStore {
    var selection: SidebarDestination? = .extraBar
    var extraBarConfiguration: ExtraBarConfiguration {
        didSet {
            preferencesStore.extraBarConfiguration = extraBarConfiguration
        }
    }
    var preferencesStore: ExtraBarPreferencesStore
    var tickers: [String: FuturesTicker] = [:]
    var connectionState: ExtraBarConnectionState = .disconnected
    var symbolCatalog: [String]
    var isLoadingSymbolCatalog = false
    var symbolCatalogError: String?

    private let streamClient = BinanceFuturesStreamClient()
    private let exchangeInfoClient: BinanceFuturesExchangeInfoClient
    private let cryptoIconStore: CryptoIconStore
    private let priceAlertPushService = PriceAlertPushService()
    private var pendingPriceEvents: [String: BinancePriceEvent] = [:]
    private var publishLoopTask: Task<Void, Never>?

    init(
        preferencesStore: ExtraBarPreferencesStore,
        exchangeInfoClient: BinanceFuturesExchangeInfoClient,
        cryptoIconStore: CryptoIconStore
    ) {
        self.preferencesStore = preferencesStore
        self.exchangeInfoClient = exchangeInfoClient
        self.cryptoIconStore = cryptoIconStore
        self.extraBarConfiguration = preferencesStore.extraBarConfiguration
        self.symbolCatalog = Self.defaultAvailableSymbols
        startExtraBarStream()
        refreshSymbolCatalog()
    }

    convenience init() {
        self.init(
            preferencesStore: ExtraBarPreferencesStore(),
            exchangeInfoClient: BinanceFuturesExchangeInfoClient(),
            cryptoIconStore: CryptoIconStore()
        )
    }

    deinit {
        let streamClient = streamClient
        Task {
            await streamClient.disconnect()
        }
    }

    var enabledSymbols: [String] {
        sortedTrackedItems
            .filter(\.isEnabled)
            .map(\.symbol)
    }

    var sortedTrackedItems: [ExtraBarItem] {
        extraBarConfiguration.items.sorted { lhs, rhs in
            lhs.symbol.localizedStandardCompare(rhs.symbol) == .orderedAscending
        }
    }

    var availableSymbols: [String] {
        let trackedSymbols = Set(extraBarConfiguration.items.map(\.symbol))
        return symbolCatalog
            .filter { !trackedSymbols.contains($0) }
            .sorted { lhs, rhs in
                lhs.localizedStandardCompare(rhs) == .orderedAscending
            }
    }

    var orderedTickers: [FuturesTicker] {
        enabledSymbols.compactMap { tickers[$0] }
    }

    var decimalPlaceOptions: [Int] {
        Array(0...8)
    }

    func startExtraBarStream() {
        let symbols = enabledSymbols
        guard extraBarConfiguration.isEnabled, !symbols.isEmpty else {
            connectionState = .disconnected
            pendingPriceEvents.removeAll()
            publishLoopTask?.cancel()
            publishLoopTask = nil
            Task { await streamClient.disconnect() }
            return
        }

        startPublishLoopIfNeeded()

        Task {
            await streamClient.connect(
                symbols: symbols,
                onEvent: { [weak self] event in
                    Task { @MainActor [weak self] in
                        self?.buffer(event: event)
                    }
                },
                onStateChange: { [weak self] state in
                    Task { @MainActor [weak self] in
                        self?.connectionState = state
                    }
                }
            )
        }
    }

    func toggleExtraBar(_ isEnabled: Bool) {
        extraBarConfiguration.isEnabled = isEnabled
        startExtraBarStream()
    }

    func updateDisplayMode(_ mode: ExtraBarDisplayMode) {
        extraBarConfiguration.displayMode = mode
    }

    func updatePriceRefreshInterval(_ interval: Double) {
        let normalized = max(1, min(interval, 10))
        guard preferencesStore.windowPreferences.priceRefreshInterval != normalized else { return }

        var preferences = preferencesStore.windowPreferences
        preferences.priceRefreshInterval = normalized
        preferencesStore.windowPreferences = preferences
    }

    func handleWindowPreferencesChanged() {
        restartPublishLoop()
    }

    func addSymbol(_ symbol: String) {
        let normalized = symbol
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        guard !normalized.isEmpty else { return }
        guard !extraBarConfiguration.items.contains(where: { $0.symbol == normalized }) else { return }

        extraBarConfiguration.items.append(
            ExtraBarItem(symbol: normalized, alias: Self.defaultAlias(for: normalized))
        )
        sortTrackedItems()
        startExtraBarStream()
        ExtraBarWindowController.shared.applyPreferences(from: self)
    }

    func toggleSymbol(_ symbol: String) {
        guard let index = extraBarConfiguration.items.firstIndex(where: { $0.symbol == symbol }) else { return }
        extraBarConfiguration.items[index].isEnabled.toggle()
        startExtraBarStream()
        ExtraBarWindowController.shared.applyPreferences(from: self)
    }

    func updateDecimalPlaces(for symbol: String, to decimalPlaces: Int) {
        guard let index = extraBarConfiguration.items.firstIndex(where: { $0.symbol == symbol }) else { return }

        let clampedValue = max(0, min(decimalPlaces, 8))
        guard extraBarConfiguration.items[index].decimalPlaces != clampedValue else { return }

        extraBarConfiguration.items[index].decimalPlaces = clampedValue

        if let ticker = tickers[symbol] {
            tickers[symbol] = makeTicker(
                symbol: symbol,
                price: ticker.price,
                eventTime: ticker.eventTime
            )
        }

        ExtraBarWindowController.shared.applyPreferences(from: self)
    }

    func removeSymbol(_ symbol: String) {
        let iconPath = extraBarConfiguration.items.first(where: { $0.symbol == symbol })?.customIconPath
        cryptoIconStore.removeStoredIcon(at: iconPath)
        extraBarConfiguration.items.removeAll { $0.symbol == symbol }
        tickers.removeValue(forKey: symbol)
        startExtraBarStream()
        ExtraBarWindowController.shared.applyPreferences(from: self)
    }

    func assignCustomIcon(for symbol: String) {
        guard let index = extraBarConfiguration.items.firstIndex(where: { $0.symbol == symbol }) else { return }
        guard let path = cryptoIconStore.chooseAndStoreIcon(for: symbol) else { return }

        if let existingPath = extraBarConfiguration.items[index].customIconPath, existingPath != path {
            cryptoIconStore.removeStoredIcon(at: existingPath)
        }

        extraBarConfiguration.items[index].customIconPath = path
        ExtraBarWindowController.shared.applyPreferences(from: self)
    }

    func removeCustomIcon(for symbol: String) {
        guard let index = extraBarConfiguration.items.firstIndex(where: { $0.symbol == symbol }) else { return }
        cryptoIconStore.removeStoredIcon(at: extraBarConfiguration.items[index].customIconPath)
        extraBarConfiguration.items[index].customIconPath = nil
        ExtraBarWindowController.shared.applyPreferences(from: self)
    }

    func customIconPath(for symbol: String) -> String? {
        extraBarConfiguration.items.first(where: { $0.symbol == symbol })?.customIconPath
    }

    func lowPriceAlertInput(for symbol: String) -> String {
        guard let item = extraBarConfiguration.items.first(where: { $0.symbol == symbol }) else { return "" }
        guard let value = item.lowPriceAlert else { return "" }
        return Self.decimalText(value)
    }

    func highPriceAlertInput(for symbol: String) -> String {
        guard let item = extraBarConfiguration.items.first(where: { $0.symbol == symbol }) else { return "" }
        guard let value = item.highPriceAlert else { return "" }
        return Self.decimalText(value)
    }

    @discardableResult
    func updateLowPriceAlert(for symbol: String, thresholdText: String) -> Bool {
        updatePriceAlert(for: symbol, thresholdText: thresholdText, type: .low)
    }

    @discardableResult
    func updateHighPriceAlert(for symbol: String, thresholdText: String) -> Bool {
        updatePriceAlert(for: symbol, thresholdText: thresholdText, type: .high)
    }

    func refreshSymbolCatalog() {
        guard !isLoadingSymbolCatalog else { return }

        isLoadingSymbolCatalog = true
        symbolCatalogError = nil

        Task {
            do {
                let symbols = try await exchangeInfoClient.fetchUSDTPerpetualSymbols()
                await MainActor.run {
                    self.symbolCatalog = symbols.isEmpty ? Self.defaultAvailableSymbols : symbols
                    self.isLoadingSymbolCatalog = false
                }
            } catch {
                await MainActor.run {
                    self.symbolCatalog = Self.defaultAvailableSymbols
                    self.symbolCatalogError = error.localizedDescription
                    self.isLoadingSymbolCatalog = false
                }
            }
        }
    }

    private func buffer(event: BinancePriceEvent) {
        pendingPriceEvents[event.symbol] = event
    }

    private func restartPublishLoop() {
        publishLoopTask?.cancel()
        publishLoopTask = nil
        startPublishLoopIfNeeded()
    }

    private func startPublishLoopIfNeeded() {
        guard publishLoopTask == nil else { return }
        guard extraBarConfiguration.isEnabled, !enabledSymbols.isEmpty else { return }

        publishLoopTask = Task { @MainActor [weak self] in
            guard let self else { return }

            while !Task.isCancelled {
                let interval = self.preferencesStore.windowPreferences.priceRefreshInterval
                let nanoseconds = UInt64(max(interval, 1) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: nanoseconds)
                guard !Task.isCancelled else { return }
                self.publishPendingEvents()
            }
        }
    }

    private func publishPendingEvents() {
        guard !pendingPriceEvents.isEmpty else { return }

        let events = pendingPriceEvents.values.sorted { lhs, rhs in
            lhs.symbol.localizedStandardCompare(rhs.symbol) == .orderedAscending
        }
        pendingPriceEvents.removeAll(keepingCapacity: true)

        var nextTickers = tickers
        var hasChanges = false

        for event in events {
            let ticker = makeTicker(
                symbol: event.symbol,
                price: event.markPrice,
                eventTime: event.eventTime
            )

            evaluatePriceAlertsIfNeeded(for: ticker)

            if nextTickers[event.symbol] != ticker {
                nextTickers[event.symbol] = ticker
                hasChanges = true
            }
        }

        if hasChanges {
            tickers = nextTickers
        }
    }

    private static func defaultAlias(for symbol: String) -> String {
        let suffixes = ["USDT", "USDC", "BUSD", "USD", "FDUSD", "TUSD"]

        for suffix in suffixes where symbol.hasSuffix(suffix) {
            return String(symbol.dropLast(suffix.count))
        }

        return symbol
    }

    private func sortTrackedItems() {
        extraBarConfiguration.items.sort { lhs, rhs in
            lhs.symbol.localizedStandardCompare(rhs.symbol) == .orderedAscending
        }
    }

    @discardableResult
    private func updatePriceAlert(
        for symbol: String,
        thresholdText: String,
        type: PriceAlertType
    ) -> Bool {
        guard let index = extraBarConfiguration.items.firstIndex(where: { $0.symbol == symbol }) else { return false }

        let trimmed = thresholdText.trimmingCharacters(in: .whitespacesAndNewlines)
        var item = extraBarConfiguration.items[index]
        let previous = item

        if trimmed.isEmpty {
            switch type {
            case .low:
                item.lowPriceAlert = nil
                item.lowPriceAlertTriggered = false
            case .high:
                item.highPriceAlert = nil
                item.highPriceAlertTriggered = false
            }
        } else {
            guard let value = Self.parseDecimalInput(trimmed), value > 0 else { return false }

            switch type {
            case .low:
                item.lowPriceAlert = value
                item.lowPriceAlertTriggered = false
            case .high:
                item.highPriceAlert = value
                item.highPriceAlertTriggered = false
            }
        }

        guard item != previous else { return true }
        extraBarConfiguration.items[index] = item
        return true
    }

    private func evaluatePriceAlertsIfNeeded(for ticker: FuturesTicker) {
        guard let index = extraBarConfiguration.items.firstIndex(where: { $0.symbol == ticker.symbol }) else { return }

        var item = extraBarConfiguration.items[index]
        var changed = false

        if
            let threshold = item.lowPriceAlert,
            !item.lowPriceAlertTriggered,
            ticker.price < threshold
        {
            item.lowPriceAlertTriggered = true
            changed = true
            sendPriceAlertPush(symbol: item.symbol, currentPrice: ticker.priceText)
        }

        if
            let threshold = item.highPriceAlert,
            !item.highPriceAlertTriggered,
            ticker.price > threshold
        {
            item.highPriceAlertTriggered = true
            changed = true
            sendPriceAlertPush(symbol: item.symbol, currentPrice: ticker.priceText)
        }

        if changed {
            extraBarConfiguration.items[index] = item
        }
    }

    private func sendPriceAlertPush(symbol: String, currentPrice: String) {
        Task {
            await priceAlertPushService.send(symbol: symbol, currentPrice: currentPrice)
        }
    }

    private func makeTicker(
        symbol: String,
        price: Decimal,
        eventTime: Date
    ) -> FuturesTicker {
        let decimalPlaces = extraBarConfiguration.items.first(where: { $0.symbol == symbol })?.decimalPlaces ?? 4

        return FuturesTicker(
            symbol: symbol,
            price: price,
            priceText: PriceFormatter.format(price, decimalPlaces: decimalPlaces),
            eventTime: eventTime
        )
    }

    static let defaultAvailableSymbols = [
        "1000BONKUSDT",
        "1000PEPEUSDT",
        "AAVEUSDT",
        "ADAUSDT",
        "APTUSDT",
        "ARBUSDT",
        "ATOMUSDT",
        "AVAXUSDT",
        "BCHUSDT",
        "BNBUSDT",
        "DOGEUSDT",
        "DOTUSDT",
        "ENAUSDT",
        "ETCUSDT",
        "ETHUSDT",
        "FILUSDT",
        "FTMUSDT",
        "INJUSDT",
        "LINKUSDT",
        "LTCUSDT",
        "NEARUSDT",
        "OPUSDT",
        "ORDIUSDT",
        "SEIUSDT",
        "SOLUSDT",
        "SUIUSDT",
        "TIAUSDT",
        "TONUSDT",
        "TRXUSDT",
        "UNIUSDT",
        "WIFUSDT",
        "XLMUSDT",
        "XRPUSDT"
    ]

    private static func parseDecimalInput(_ text: String) -> Decimal? {
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        return Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
    }

    private static func decimalText(_ value: Decimal) -> String {
        NSDecimalNumber(decimal: value).stringValue
    }
}

private enum PriceAlertType {
    case low
    case high
}

private enum PriceFormatter {
    static func format(_ value: Decimal, decimalPlaces: Int) -> String {
        formatter(decimalPlaces: decimalPlaces).string(from: value as NSDecimalNumber) ?? "--"
    }

    static func formatSigned(_ value: Decimal, decimalPlaces: Int) -> String {
        let absolute = formatter(decimalPlaces: decimalPlaces).string(from: abs(value) as NSDecimalNumber) ?? "0"
        let prefix = value >= 0 ? "+" : "-"
        return "\(prefix)\(absolute)"
    }

    static func formatSignedPercent(_ value: Decimal) -> String {
        let absolute = percentFormatter.string(from: abs(value) as NSDecimalNumber) ?? "0.00"
        let prefix = value >= 0 ? "+" : "-"
        return "\(prefix)\(absolute)%"
    }
}

private extension NumberFormatter {
    static func make(decimalPlaces: Int) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = decimalPlaces
        formatter.maximumFractionDigits = decimalPlaces
        return formatter
    }
}

private extension PriceFormatter {
    static let formatters: [NumberFormatter] = (0...8).map { NumberFormatter.make(decimalPlaces: $0) }
    static let percentFormatter: NumberFormatter = NumberFormatter.make(decimalPlaces: 2)

    static func formatter(decimalPlaces: Int) -> NumberFormatter {
        formatters[max(0, min(decimalPlaces, 8))]
    }
}

private func abs(_ decimal: Decimal) -> Decimal {
    decimal < 0 ? -decimal : decimal
}
