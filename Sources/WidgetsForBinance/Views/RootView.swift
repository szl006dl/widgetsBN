import SwiftUI

struct RootView: View {
    @Bindable var store: AppStore

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $store.selection)
        } detail: {
            ScrollView(.vertical, showsIndicators: true) {
                DetailContainerView(store: store)
                    .frame(maxWidth: 1320, alignment: .topLeading)
                    .padding(32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                LinearGradient(
                    colors: [Color.black, Color(red: 0.14, green: 0.14, blue: 0.16)],
                    startPoint: .bottom,
                    endPoint: .top
                )
            )
        }
        .navigationSplitViewColumnWidth(min: 220, ideal: 260)
    }
}

private struct DetailContainerView: View {
    @Bindable var store: AppStore

    var body: some View {
        Group {
            switch store.selection ?? .extraBar {
            case .watchlist:
                PlaceholderScreen(
                    title: "Watchlist",
                    description: "后续这里可以接自选列表与合约筛选器。"
                )
            case .portfolio:
                PlaceholderScreen(
                    title: "Portfolio",
                    description: "后续这里可以接持仓、PnL 与账户视图。"
                )
            case .menuBar:
                PlaceholderScreen(
                    title: "Menu Bar",
                    description: "菜单栏模式已经预留，后续可以接紧凑型报价与快捷操作。"
                )
            case .extraBar:
                ExtraBarScreen(store: store)
            case .subscription:
                PlaceholderScreen(
                    title: "Subscription",
                    description: "这里先保留订阅入口，后续可以加套餐状态与授权逻辑。"
                )
            case .settings:
                PlaceholderScreen(
                    title: "Settings",
                    description: "后续可补充刷新频率、主题、默认合约和通知配置。"
                )
            case .about:
                AboutScreen()
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}
