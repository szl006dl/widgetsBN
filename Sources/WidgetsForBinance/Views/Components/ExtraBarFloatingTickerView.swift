import SwiftUI
import FactoryKit

struct ExtraBarFloatingTickerView: View {
    @Bindable var store: AppStore

    private var visibleTickers: [FuturesTicker] {
        store.enabledSymbols.map { symbol in
            store.tickers[symbol] ?? FuturesTicker(
                symbol: symbol,
                price: 0,
                priceText: "--",
                eventTime: .now
            )
        }
    }

    var body: some View {
        FloatingTickerContent(
            tickers: visibleTickers,
            preferences: store.preferencesStore.windowPreferences,
            iconPath: { store.customIconPath(for: $0) }
        )
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background {
            Rectangle()
                .fill(theme.background)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(theme.border.opacity(0.8))
                .frame(height: 1)
        }
        .overlay {
            Rectangle()
                .stroke(theme.border, lineWidth: 1)
        }
        .fixedSize(horizontal: true, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Extra Bar realtime futures prices")
    }

    private var theme: ExtraBarTheme {
        Container.shared.extraBarThemeProvider().floatingBarTheme()
    }

    private var placeholder: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)

            Text(store.connectionState.title)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

            Text("Waiting for prices")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.62))
        }
        .frame(height: 40)
        .padding(.horizontal, 10)
    }

    private var statusColor: Color {
        switch store.connectionState {
        case .disconnected:
            .gray
        case .connecting:
            .orange
        case .live:
            .green
        case .failed:
            .red
        }
    }
}

private struct FloatingTickerContent: View {
    let tickers: [FuturesTicker]
    let preferences: ExtraBarWindowPreferences
    let iconPath: (String) -> String?

    private var theme: ExtraBarTheme {
        Container.shared.extraBarThemeProvider().floatingBarTheme()
    }

    var body: some View {
        Group {
            if tickers.isEmpty {
                placeholder
            } else {
                content
            }
        }
        .frame(maxWidth: preferences.limitsBarWidth ? preferences.maxWidth : nil, alignment: .leading)
        .clipped()
    }

    private var content: some View {
        tickerRow
            .frame(height: preferences.barHeight)
    }

    private var tickerRow: some View {
        HStack(spacing: 0) {
            ForEach(Array(tickers.enumerated()), id: \.element.id) { index, ticker in
                if index > 0 {
                    Divider()
                        .overlay(theme.separator)
                        .frame(height: max(28, preferences.barHeight - 12))
                }

                FloatingTickerCell(
                    ticker: ticker,
                    barHeight: preferences.barHeight,
                    customIconPath: iconPath(ticker.symbol),
                    priceFontSize: preferences.priceFontSize
                )
                .equatable()
            }
        }
    }

    private var placeholder: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Color.orange)
                .frame(width: 9, height: 9)

            Text("Waiting for prices")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.textSecondary)
        }
        .frame(height: preferences.barHeight)
        .padding(.horizontal, 10)
    }
}

private struct FloatingTickerCell: View, Equatable {
    let ticker: FuturesTicker
    let barHeight: Double
    let customIconPath: String?
    let priceFontSize: Double

    private var theme: ExtraBarTheme {
        Container.shared.extraBarThemeProvider().floatingBarTheme()
    }

    private var iconSize: CGFloat {
        max(12, min(42, CGFloat(barHeight) * 0.52))
    }

    private var effectivePriceFontSize: CGFloat {
        max(8, min(CGFloat(priceFontSize), max(10, CGFloat(barHeight) - 4)))
    }

    var body: some View {
        HStack(spacing: 9) {
            CryptoIconView(symbol: ticker.symbol, size: iconSize, customIconPath: customIconPath)

            FlipPriceText(
                text: ticker.priceText,
                fontSize: effectivePriceFontSize,
                textColor: theme.textPrimary
            )
        }
        .padding(.horizontal, 12)
        .frame(height: barHeight)
    }
}

private struct FlipPriceText: View {
    let text: String
    let fontSize: CGFloat
    let textColor: Color

    private var lineHeight: CGFloat {
        fontSize * 1.18
    }

    var body: some View {
        priceText(text)
        .frame(height: lineHeight)
        .contentTransition(.numericText())
        .animation(.easeOut(duration: 0.16), value: text)
    }

    private func priceText(_ value: String) -> some View {
        Text(value)
            .font(.system(size: fontSize, weight: .heavy, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(textColor)
            .lineLimit(1)
            .minimumScaleFactor(0.82)
    }
}
