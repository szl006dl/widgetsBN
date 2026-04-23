# Widgets for Binance

一个面向 macOS 的 SwiftUI 骨架工程，当前优先搭好了 `Extra Bar` 的基础结构。

## 当前已完成

- 左侧导航与主界面分区
- `Extra Bar` 配置模型
- `Extra Bar` 预览卡片 UI
- Binance USD-M Futures WebSocket 实时价格流
- Menu Bar 预留入口
- 后续页面占位：`Watchlist`、`Portfolio`、`Settings`、`Subscription`

## Extra Bar 数据流

1. `AppStore` 维护 `ExtraBarConfiguration`
2. 用户启用或调整合约列表后，`AppStore` 重新发起订阅
3. `BinanceFuturesStreamClient` 连接 `wss://fstream.binance.com/stream`
4. 每个合约使用 `<symbol>@markPrice@1s` 流
5. UI 根据最新价格和上一笔价格生成涨跌颜色与展示文本

## 主要文件

- `Sources/WidgetsForBinance/ViewModels/AppStore.swift`
- `Sources/WidgetsForBinance/Services/BinanceFuturesStreamClient.swift`
- `Sources/WidgetsForBinance/Views/Screens/ExtraBarScreen.swift`
- `Sources/WidgetsForBinance/Views/Components/ExtraBarTickerCard.swift`

## 当前支持

- 自定义新增需要监控的合约，例如 `BTCUSDT`、`DOGEUSDT`
- 启用/停用单个监控项
- 删除不再关注的币种
- 本地持久化监控列表与悬浮条布局偏好，重启应用后继续保留
