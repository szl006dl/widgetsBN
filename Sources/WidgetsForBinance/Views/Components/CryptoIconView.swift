import AppKit
import SwiftUI

struct CryptoIconView: View {
    let symbol: String
    var size: CGFloat = 28
    var customIconPath: String?

    private var shortName: String {
        SymbolVisuals.shortName(for: symbol)
    }

    private var tint: Color {
        SymbolVisuals.tint(for: symbol)
    }

    private var iconURL: URL? {
        URL(string: "https://cryptoicons.org/api/icon/\(shortName.lowercased())/200")
    }

    var body: some View {
        Group {
            if let customIconPath, let image = CustomIconCache.image(at: customIconPath) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                AsyncImage(url: iconURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                    default:
                        fallbackBadge
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityLabel(shortName)
    }

    private var fallbackBadge: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.34),
                            tint.opacity(0.95)
                        ],
                        center: .topLeading,
                        startRadius: 1,
                        endRadius: size * 0.7
                    )
                )

            Text(SymbolVisuals.badgeText(for: shortName))
                .font(.system(size: max(10, size * 0.4), weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.35), radius: 1, x: 0, y: 1)
        }
    }
}

private enum CustomIconCache {
    nonisolated(unsafe) static var images: [String: NSImage] = [:]

    static func image(at path: String) -> NSImage? {
        if let cached = images[path] { return cached }
        guard let image = NSImage(contentsOfFile: path) else { return nil }
        images[path] = image
        return image
    }
}

enum SymbolVisuals {
    static func shortName(for symbol: String) -> String {
        let suffixes = ["USDT", "USDC", "BUSD", "USD", "FDUSD", "TUSD"]
        return suffixes.reduce(symbol.uppercased()) { partial, suffix in
            partial.hasSuffix(suffix) ? String(partial.dropLast(suffix.count)) : partial
        }
    }

    static func badgeText(for shortName: String) -> String {
        switch shortName {
        case "BTC":
            "B"
        case "ETH":
            "E"
        case "SOL":
            "S"
        case "BNB":
            "B"
        case "DOGE":
            "D"
        case "ADA":
            "A"
        case "XRP":
            "X"
        default:
            String(shortName.prefix(2))
        }
    }

    static func tint(for symbol: String) -> Color {
        switch shortName(for: symbol) {
        case "BTC":
            Color(red: 0.95, green: 0.55, blue: 0.12)
        case "ETH":
            Color(red: 0.47, green: 0.54, blue: 0.95)
        case "SOL":
            Color(red: 0.43, green: 0.29, blue: 0.96)
        case "BNB":
            Color(red: 0.95, green: 0.72, blue: 0.18)
        case "DOGE":
            Color(red: 0.71, green: 0.61, blue: 0.27)
        case "ADA":
            Color(red: 0.18, green: 0.42, blue: 0.95)
        case "XRP":
            Color(red: 0.9, green: 0.9, blue: 0.82)
        default:
            Color(hue: stableHue(for: symbol), saturation: 0.72, brightness: 0.92)
        }
    }

    private static func stableHue(for symbol: String) -> Double {
        let scalarSum = symbol.unicodeScalars.reduce(0) { partial, scalar in
            partial + Int(scalar.value)
        }

        return Double(scalarSum % 360) / 360
    }
}
