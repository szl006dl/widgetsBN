import SwiftUI

struct ExtraBarTickerCard: View {
    let ticker: FuturesTicker
    let mode: ExtraBarDisplayMode
    var customIconPath: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            CryptoIconView(
                symbol: ticker.symbol,
                size: mode == .compact ? 28 : 34,
                customIconPath: customIconPath
            )

            Text(ticker.priceText)
                .font(.system(size: mode == .compact ? 22 : 28, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .padding(16)
        .frame(width: mode == .compact ? 170 : 210, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.08))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
    }
}
