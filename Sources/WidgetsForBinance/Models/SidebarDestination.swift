import SwiftUI

enum SidebarDestination: String, CaseIterable, Identifiable {
    case watchlist
    case portfolio
    case menuBar
    case extraBar
    case subscription
    case settings
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .watchlist: "Watchlist"
        case .portfolio: "Portfolio"
        case .menuBar: "Menu Bar"
        case .extraBar: "Extra Bar"
        case .subscription: "Subscription"
        case .settings: "Settings"
        case .about: "About"
        }
    }

    var systemImage: String {
        switch self {
        case .watchlist: "chart.line.uptrend.xyaxis"
        case .portfolio: "briefcase"
        case .menuBar: "menubar.rectangle"
        case .extraBar: "rectangle.topthird.inset.filled"
        case .subscription: "key.horizontal"
        case .settings: "gearshape"
        case .about: "info.circle"
        }
    }
}
