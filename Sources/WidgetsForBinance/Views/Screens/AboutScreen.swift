import SwiftUI

struct AboutScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Widgets for Binance")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text("一个面向 macOS 的加密行情小组件骨架，当前已经预留 Watchlist、Menu Bar 与 Extra Bar 的扩展位。")
                .font(.title3)
                .foregroundStyle(.white.opacity(0.78))

            VStack(alignment: .leading, spacing: 8) {
                Text("Data Provider")
                    .font(.headline)
                    .foregroundStyle(.orange)
                Text("Binance USD-M Futures WebSocket")
                    .foregroundStyle(.white)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
