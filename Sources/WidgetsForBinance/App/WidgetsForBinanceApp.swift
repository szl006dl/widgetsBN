import SwiftUI
import FactoryKit

@main
struct WidgetsForBinanceApp: App {
    @State private var store = AppStore(
        preferencesStore: Container.shared.preferencesStore(),
        exchangeInfoClient: Container.shared.exchangeInfoClient(),
        cryptoIconStore: Container.shared.cryptoIconStore()
    )

    init() {
        Container.shared.crashReporter().configureIfAvailable()
    }

    var body: some Scene {
        WindowGroup("Widgets for Binance") {
            RootView(store: store)
                .frame(minWidth: 1240, minHeight: 860)
                .onAppear {
                    ExtraBarWindowController.shared.show(store: store)
                }
                .onChange(of: store.extraBarConfiguration.isEnabled) { _, isEnabled in
                    ExtraBarWindowController.shared.setVisible(isEnabled)
                }
                .onChange(of: store.preferencesStore.windowPreferences) { _, _ in
                    store.handleWindowPreferencesChanged()
                    ExtraBarWindowController.shared.applyPreferences(from: store)
                }
        }
        .defaultSize(width: 1360, height: 920)

        MenuBarExtra("WFB", systemImage: "bitcoinsign.square.fill") {
            MenuBarTickerView(store: store)
                .frame(width: 320)
        }
        .menuBarExtraStyle(.window)
    }
}
