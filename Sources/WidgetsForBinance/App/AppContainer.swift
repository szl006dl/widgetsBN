import FactoryKit

extension Container {
    var preferencesStore: Factory<ExtraBarPreferencesStore> {
        self { @MainActor in ExtraBarPreferencesStore() }
            .singleton
    }

    var extraBarScheduler: Factory<ExtraBarScheduler> {
        self { @MainActor in ExtraBarScheduler() }
            .singleton
    }

    var extraBarThemeProvider: Factory<ExtraBarThemeProviding> {
        self { DynamicColorExtraBarThemeService() }
            .singleton
    }

    var exchangeInfoClient: Factory<BinanceFuturesExchangeInfoClient> {
        self { BinanceFuturesExchangeInfoClient() }
            .singleton
    }

    var cryptoIconStore: Factory<CryptoIconStore> {
        self { @MainActor in CryptoIconStore() }
            .singleton
    }

    var crashReporter: Factory<CrashReporting> {
        self { FirebaseCrashReportingService() }
            .singleton
    }
}
