import Foundation
import Defaults

enum ExtraBarDisplayMode: String, CaseIterable, Identifiable, Codable, Defaults.Serializable {
    case compact
    case detailed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .compact: "Compact"
        case .detailed: "Detailed"
        }
    }
}

enum ExtraBarAlignment: String, CaseIterable, Identifiable, Codable, Defaults.Serializable {
    case left
    case center
    case right

    var id: String { rawValue }

    var title: String {
        switch self {
        case .left: "Left"
        case .center: "Center"
        case .right: "Right"
        }
    }
}

enum ExtraBarPosition: String, CaseIterable, Identifiable, Codable, Defaults.Serializable {
    case top
    case bottom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .top: "Top"
        case .bottom: "Bottom"
        }
    }
}

enum ExtraBarScrollSpeed: Double, CaseIterable, Identifiable, Codable, Defaults.Serializable {
    case slow = 0.65
    case medium = 1
    case fast = 1.45

    var id: Double { rawValue }

    var title: String {
        switch self {
        case .slow: "Slow"
        case .medium: "Medium"
        case .fast: "Fast"
        }
    }
}

enum ExtraBarTriggerKey: String, CaseIterable, Identifiable, Codable, Defaults.Serializable {
    case shift
    case control
    case command
    case option

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shift: "Shift"
        case .control: "Control"
        case .command: "Command"
        case .option: "Option"
        }
    }
}

struct ExtraBarWindowPreferences: Codable, Equatable, Defaults.Serializable {
    var limitsBarWidth: Bool = true
    var maxWidth: Double = 1_150
    var barHeight: Double = 56
    var priceFontSize: Double = 28
    var priceRefreshInterval: Double = 2
    var scrollSpeed: ExtraBarScrollSpeed = .medium
    var alignment: ExtraBarAlignment = .right
    var position: ExtraBarPosition = .top
    var displaysOnAllDesktops: Bool = true
    var autoHidesWhenMouseIsClose: Bool = true
    var hideDistance: Double = 100
    var triggerKey: ExtraBarTriggerKey = .shift

    var refreshCronPattern: String {
        "*/2 * * * * *"
    }

    var animationDuration: Double {
        switch scrollSpeed {
        case .slow:
            0.32
        case .medium:
            0.22
        case .fast:
            0.14
        }
    }
}

struct ExtraBarItem: Identifiable, Hashable, Codable, Defaults.Serializable {
    let id: String
    var symbol: String
    var alias: String
    var isEnabled: Bool
    var decimalPlaces: Int
    var customIconPath: String?

    init(
        symbol: String,
        alias: String? = nil,
        isEnabled: Bool = true,
        decimalPlaces: Int = 4,
        customIconPath: String? = nil
    ) {
        let normalized = symbol.uppercased()
        self.id = normalized
        self.symbol = normalized
        self.alias = alias ?? normalized
        self.isEnabled = isEnabled
        self.decimalPlaces = decimalPlaces
        self.customIconPath = customIconPath
    }
}

struct ExtraBarConfiguration: Codable, Defaults.Serializable {
    var isEnabled = true
    var displayMode: ExtraBarDisplayMode = .detailed
    var refreshLabel = "Buffered mark price updates"
    var items: [ExtraBarItem] = [
        ExtraBarItem(symbol: "BTCUSDT", alias: "BTC"),
        ExtraBarItem(symbol: "ETHUSDT", alias: "ETH"),
        ExtraBarItem(symbol: "SOLUSDT", alias: "SOL")
    ]
}

enum ExtraBarConnectionState: Equatable {
    case disconnected
    case connecting
    case live
    case failed(String)

    var title: String {
        switch self {
        case .disconnected: "Disconnected"
        case .connecting: "Connecting"
        case .live: "Live"
        case .failed: "Connection Failed"
        }
    }

    var detail: String {
        switch self {
        case .disconnected:
            "Extra Bar 已关闭，当前没有连接实时行情。"
        case .connecting:
            "正在连接 Binance 合约实时价格流。"
        case .live:
            "已连接 Binance USD-M Futures WebSocket。"
        case .failed(let message):
            message
        }
    }
}

struct FuturesTicker: Identifiable, Equatable {
    let id: String
    let symbol: String
    let price: Decimal
    let priceText: String
    let eventTime: Date

    init(
        symbol: String,
        price: Decimal,
        priceText: String,
        eventTime: Date
    ) {
        self.id = symbol
        self.symbol = symbol
        self.price = price
        self.priceText = priceText
        self.eventTime = eventTime
    }
}
