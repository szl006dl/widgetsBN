import Testing
@testable import WidgetsForBinance

@Test func reconnectPolicyUsesExponentialBackoffAndCapsDelay() async throws {
    let policy = BinanceStreamReconnectPolicy(
        initialDelay: 1,
        maximumDelay: 30,
        multiplier: 2
    )

    #expect(policy.delay(forAttempt: 0) == 1)
    #expect(policy.delay(forAttempt: 1) == 2)
    #expect(policy.delay(forAttempt: 2) == 4)
    #expect(policy.delay(forAttempt: 5) == 30)
}

@MainActor
@Test func addSymbolNormalizesAndAvoidsDuplicates() async throws {
    let store = AppStore()

    store.addSymbol("adausdt")
    store.addSymbol("ADAUSDT")

    #expect(store.extraBarConfiguration.items.contains(where: { $0.symbol == "ADAUSDT" }))
    #expect(store.extraBarConfiguration.items.filter { $0.symbol == "ADAUSDT" }.count == 1)
    #expect(store.extraBarConfiguration.items.first(where: { $0.symbol == "ADAUSDT" })?.alias == "ADA")
}

@MainActor
@Test func trackedSymbolsStayAlphabeticallySorted() async throws {
    let store = AppStore()

    store.removeSymbol("BTCUSDT")
    store.removeSymbol("ETHUSDT")
    store.removeSymbol("SOLUSDT")
    store.addSymbol("XRPUSDT")
    store.addSymbol("ADAUSDT")
    store.addSymbol("DOGEUSDT")

    #expect(store.sortedTrackedItems.map(\.symbol) == ["ADAUSDT", "DOGEUSDT", "XRPUSDT"])
}

@MainActor
@Test func decimalPlacesCanBeCustomizedPerSymbol() async throws {
    let store = AppStore()

    store.addSymbol("BTCUSDT")
    store.addSymbol("ETHUSDT")
    store.updateDecimalPlaces(for: "BTCUSDT", to: 1)
    store.updateDecimalPlaces(for: "ETHUSDT", to: 6)

    #expect(store.extraBarConfiguration.items.first(where: { $0.symbol == "BTCUSDT" })?.decimalPlaces == 1)
    #expect(store.extraBarConfiguration.items.first(where: { $0.symbol == "ETHUSDT" })?.decimalPlaces == 6)
}

@MainActor
@Test func windowPreferencesPersistThroughDefaultsStore() async throws {
    let store = ExtraBarPreferencesStore()
    let original = store.windowPreferences

    var preferences = original
    preferences.alignment = .center
    preferences.position = .bottom
    preferences.maxWidth = 900
    preferences.barHeight = 72
    preferences.priceFontSize = 32
    store.windowPreferences = preferences

    let reloaded = ExtraBarPreferencesStore()
    #expect(reloaded.windowPreferences.alignment == .center)
    #expect(reloaded.windowPreferences.position == .bottom)
    #expect(reloaded.windowPreferences.maxWidth == 900)
    #expect(reloaded.windowPreferences.barHeight == 72)
    #expect(reloaded.windowPreferences.priceFontSize == 32)

    reloaded.windowPreferences = original
}

@MainActor
@Test func extraBarConfigurationPersistsCustomSymbols() async throws {
    let preferencesStore = ExtraBarPreferencesStore()
    let original = preferencesStore.extraBarConfiguration

    var configuration = original
    configuration.items = [
        ExtraBarItem(symbol: "DOGEUSDT", alias: "DOGE", decimalPlaces: 5, customIconPath: "/tmp/doge.png"),
        ExtraBarItem(symbol: "XRPUSDT", alias: "XRP", isEnabled: false, decimalPlaces: 2, customIconPath: "/tmp/xrp.png")
    ]
    preferencesStore.extraBarConfiguration = configuration

    let reloaded = AppStore(
        preferencesStore: ExtraBarPreferencesStore(),
        exchangeInfoClient: BinanceFuturesExchangeInfoClient(),
        cryptoIconStore: CryptoIconStore()
    )
    #expect(reloaded.extraBarConfiguration.items.map(\.symbol) == ["DOGEUSDT", "XRPUSDT"])
    #expect(reloaded.extraBarConfiguration.items.map(\.isEnabled) == [true, false])
    #expect(reloaded.extraBarConfiguration.items.map(\.decimalPlaces) == [5, 2])
    #expect(reloaded.extraBarConfiguration.items.map(\.customIconPath) == ["/tmp/doge.png", "/tmp/xrp.png"])

    preferencesStore.extraBarConfiguration = original
}
