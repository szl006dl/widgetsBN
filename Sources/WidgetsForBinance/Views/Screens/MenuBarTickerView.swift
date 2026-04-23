import SwiftUI

struct MenuBarTickerView: View {
    @Bindable var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Realtime Futures")
                .font(.headline)

            if store.orderedTickers.isEmpty {
                Text("No active contracts")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(store.orderedTickers) { ticker in
                    HStack {
                        Text(ticker.symbol)
                            .font(.system(.body, design: .monospaced))
                        Spacer()
                        Text(ticker.priceText)
                            .monospacedDigit()
                    }
                }
            }
        }
        .padding(16)
    }
}
