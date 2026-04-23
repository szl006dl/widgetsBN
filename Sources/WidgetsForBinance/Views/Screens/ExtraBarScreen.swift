import Foundation
import SwiftUI

struct ExtraBarScreen: View {
    @Bindable var store: AppStore
    @State private var selectedSymbol = ""
    @State private var lowAlertDrafts: [String: String] = [:]
    @State private var highAlertDrafts: [String: String] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            header
            connectionStatus
            preview
            controls
            windowOptions
            trackedSymbols
            iconManagement
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Extra Bar")
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text("先把结构搭起来：合约列表、显示模式、启停开关，以及 Binance USD-M Futures 的实时价格流。")
                .font(.title3)
                .foregroundStyle(.white.opacity(0.78))
        }
    }

    private var connectionStatus: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(statusColor)
                .frame(width: 10, height: 10)
                .padding(.top, 5)

            VStack(alignment: .leading, spacing: 6) {
                Text(store.connectionState.title)
                    .font(.headline)
                    .foregroundStyle(.white)

                Text(store.connectionState.detail)
                    .foregroundStyle(.white.opacity(0.78))
            }

            Spacer()
        }
        .cardStyle()
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("Preview")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(store.orderedTickers) { ticker in
                        ExtraBarTickerCard(
                            ticker: ticker,
                            mode: store.extraBarConfiguration.displayMode,
                            customIconPath: store.customIconPath(for: ticker.symbol)
                        )
                    }
                }
            }
        }
        .cardStyle()
    }

    private var controls: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                sectionTitle("Behavior")

                Toggle("Enable Extra Bar", isOn: Binding(
                    get: { store.extraBarConfiguration.isEnabled },
                    set: { store.toggleExtraBar($0) }
                ))

                Picker("Display Mode", selection: Binding(
                    get: { store.extraBarConfiguration.displayMode },
                    set: { store.updateDisplayMode($0) }
                )) {
                    ForEach(ExtraBarDisplayMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(store.extraBarConfiguration.refreshLabel)
                    .foregroundStyle(.secondary)

                labeledSlider(
                    title: "Refresh",
                    valueText: refreshIntervalLabel,
                    value: Binding(
                        get: { windowPreferences.priceRefreshInterval },
                        set: { store.updatePriceRefreshInterval($0) }
                    ),
                    range: 1...10,
                    step: 1
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()

            VStack(alignment: .leading, spacing: 14) {
                sectionTitle("Add Contract")

                HStack(alignment: .center, spacing: 10) {
                    Picker("选择币种", selection: $selectedSymbol) {
                        Text("请选择一个币种").tag("")

                        ForEach(store.availableSymbols, id: \.self) { symbol in
                            Text(symbol).tag(symbol)
                        }
                    }
                    .pickerStyle(.menu)

                    Button {
                        store.refreshSymbolCatalog()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                    .disabled(store.isLoadingSymbolCatalog)
                }

                Button("Add Symbol") {
                    store.addSymbol(selectedSymbol)
                    selectedSymbol = ""
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedSymbol.isEmpty)

                if store.isLoadingSymbolCatalog {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text("正在从 Binance 读取全量可交易合约...")
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                } else if let error = store.symbolCatalogError {
                    Text("Binance 合约目录加载失败，当前使用内置列表。\(error)")
                        .font(.footnote)
                        .foregroundStyle(.orange.opacity(0.9))
                } else {
                    Text("下拉列表会自动读取 Binance 全量 USD-M 永续合约，新增后自动按 ABC 排序。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 320, alignment: .leading)
            .cardStyle()
        }
    }

    private var windowOptions: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                sectionTitle("Size & Position")

                Spacer()

                Button("Reset Layout") {
                    store.preferencesStore.resetWindowPreferences()
                    ExtraBarWindowController.shared.applyPreferences(from: store)
                }
                .buttonStyle(.bordered)
            }

            HStack(alignment: .top, spacing: 28) {
                VStack(alignment: .leading, spacing: 18) {
                    labeledToggle(
                        title: "Fixed width",
                        label: "Limit bar width",
                        isOn: preferenceBinding(\.limitsBarWidth)
                    )

                    labeledSlider(
                        title: "Max width",
                        valueText: "\(Int(windowPreferences.maxWidth))px",
                        value: preferenceBinding(\.maxWidth),
                        range: 560...1_850,
                        step: 10
                    )
                    .disabled(!windowPreferences.limitsBarWidth)
                    .opacity(windowPreferences.limitsBarWidth ? 1 : 0.45)

                    labeledSlider(
                        title: "Bar height",
                        valueText: "\(Int(windowPreferences.barHeight))px",
                        value: preferenceBinding(\.barHeight),
                        range: 20...96,
                        step: 2
                    )

                    labeledSlider(
                        title: "Price font",
                        valueText: "\(Int(windowPreferences.priceFontSize))px",
                        value: preferenceBinding(\.priceFontSize),
                        range: 8...56,
                        step: 1
                    )

                    HStack(alignment: .center, spacing: 18) {
                        settingsLabel("Response")

                        Picker("", selection: Binding(
                            get: { windowPreferences.scrollSpeed },
                            set: { updatePreference(\.scrollSpeed, to: $0) }
                        )) {
                            ForEach(ExtraBarScrollSpeed.allCases) { speed in
                                Text(speed.title).tag(speed)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 360)
                    }

                    segmentedSetting(
                        title: "Alignment",
                        selection: preferenceBinding(\.alignment),
                        values: ExtraBarAlignment.allCases
                    ) { $0.title }

                    segmentedSetting(
                        title: "Position",
                        selection: preferenceBinding(\.position),
                        values: ExtraBarPosition.allCases
                    ) { $0.title }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(.white.opacity(0.12))
                    .frame(width: 1)
                    .padding(.vertical, 4)

                VStack(alignment: .leading, spacing: 18) {
                    labeledToggle(
                        title: "Desktops",
                        label: "Display on all desktops",
                        isOn: preferenceBinding(\.displaysOnAllDesktops)
                    )

                    labeledToggle(
                        title: "Auto-hide",
                        label: "Hide bar when mouse get close",
                        isOn: preferenceBinding(\.autoHidesWhenMouseIsClose)
                    )

                    labeledSlider(
                        title: "Hide distance",
                        valueText: "\(Int(windowPreferences.hideDistance))px",
                        value: preferenceBinding(\.hideDistance),
                        range: 24...260,
                        step: 4
                    )
                    .disabled(!windowPreferences.autoHidesWhenMouseIsClose)
                    .opacity(windowPreferences.autoHidesWhenMouseIsClose ? 1 : 0.45)

                    segmentedSetting(
                        title: "Trigger key",
                        selection: preferenceBinding(\.triggerKey),
                        values: ExtraBarTriggerKey.allCases
                    ) { $0.title }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .cardStyle()
    }

    private var trackedSymbols: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("Tracked Contracts")
            Text("价格警报默认仅触发一次。触发后如需再次提醒，重新保存阈值即可重新布防。")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.65))

            ForEach(store.sortedTrackedItems) { item in
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        HStack(spacing: 12) {
                            CryptoIconView(symbol: item.symbol, size: 28, customIconPath: item.customIconPath)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.symbol)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text("Price decimals: \(item.decimalPlaces)")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.55))
                                Text(item.customIconPath == nil ? "Using default icon" : "Using uploaded icon")
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                        }

                        Spacer()

                        if let ticker = store.tickers[item.symbol] {
                            Text(ticker.priceText)
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        } else {
                            Text("Waiting for stream...")
                                .foregroundStyle(.secondary)
                        }

                        Toggle("", isOn: Binding(
                            get: { item.isEnabled },
                            set: { _ in store.toggleSymbol(item.symbol) }
                        ))
                        .labelsHidden()

                        Picker("Decimals", selection: Binding(
                            get: { item.decimalPlaces },
                            set: { store.updateDecimalPlaces(for: item.symbol, to: $0) }
                        )) {
                            ForEach(store.decimalPlaceOptions, id: \.self) { value in
                                Text("\(value)").tag(value)
                            }
                        }
                        .pickerStyle(.menu)

                        Button("Upload Icon") {
                            store.assignCustomIcon(for: item.symbol)
                        }
                        .buttonStyle(.bordered)

                        if item.customIconPath != nil {
                            Button("Remove Icon") {
                                store.removeCustomIcon(for: item.symbol)
                            }
                            .buttonStyle(.bordered)
                        }

                        Button(role: .destructive) {
                            store.removeSymbol(item.symbol)
                        } label: {
                            Label("Remove", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                    }

                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("低于阈值提醒")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))

                            HStack(spacing: 8) {
                                TextField(
                                    "例如 65000",
                                    text: lowAlertDraftBinding(for: item.symbol)
                                )
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 150)

                                Button("保存") {
                                    saveLowAlert(for: item.symbol)
                                }
                                .buttonStyle(.borderedProminent)

                                Button("清除") {
                                    clearLowAlert(for: item.symbol)
                                }
                                .buttonStyle(.bordered)
                            }

                            Text(lowAlertStatus(for: item))
                                .font(.caption2)
                                .foregroundStyle(item.lowPriceAlertTriggered ? .orange.opacity(0.95) : .white.opacity(0.55))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("高于阈值提醒")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))

                            HStack(spacing: 8) {
                                TextField(
                                    "例如 72000",
                                    text: highAlertDraftBinding(for: item.symbol)
                                )
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 150)

                                Button("保存") {
                                    saveHighAlert(for: item.symbol)
                                }
                                .buttonStyle(.borderedProminent)

                                Button("清除") {
                                    clearHighAlert(for: item.symbol)
                                }
                                .buttonStyle(.bordered)
                            }

                            Text(highAlertStatus(for: item))
                                .font(.caption2)
                                .foregroundStyle(item.highPriceAlertTriggered ? .orange.opacity(0.95) : .white.opacity(0.55))
                        }
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .cardStyle()
    }

    private var iconManagement: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("Custom Icons")

            Text("如果默认图标无法显示，可以为某个币种手动上传本地图标。上传后会优先使用你提供的图标。")
                .foregroundStyle(.white.opacity(0.72))

            ForEach(store.sortedTrackedItems) { item in
                HStack(spacing: 14) {
                    CryptoIconView(symbol: item.symbol, size: 34, customIconPath: item.customIconPath)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.symbol)
                            .foregroundStyle(.white)
                        Text(item.customIconPath ?? "No custom icon uploaded")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(1)
                    }

                    Spacer()

                    Button("Upload / Replace") {
                        store.assignCustomIcon(for: item.symbol)
                    }
                    .buttonStyle(.borderedProminent)

                    if item.customIconPath != nil {
                        Button("Clear") {
                            store.removeCustomIcon(for: item.symbol)
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
        }
        .cardStyle()
    }

    private func sectionTitle(_ value: String) -> some View {
        Text(value.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(.orange.opacity(0.9))
            .tracking(1.2)
    }

    private var windowPreferences: ExtraBarWindowPreferences {
        store.preferencesStore.windowPreferences
    }

    private var refreshIntervalLabel: String {
        "\(Int(windowPreferences.priceRefreshInterval))s"
    }

    private func preferenceBinding<Value>(
        _ keyPath: WritableKeyPath<ExtraBarWindowPreferences, Value>
    ) -> Binding<Value> {
        Binding(
            get: { store.preferencesStore.windowPreferences[keyPath: keyPath] },
            set: { updatePreference(keyPath, to: $0) }
        )
    }

    private func updatePreference<Value>(
        _ keyPath: WritableKeyPath<ExtraBarWindowPreferences, Value>,
        to value: Value
    ) {
        var preferences = store.preferencesStore.windowPreferences
        preferences[keyPath: keyPath] = value
        store.preferencesStore.windowPreferences = preferences
    }

    private func settingsLabel(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(.white.opacity(0.82))
            .frame(width: 132, alignment: .trailing)
    }

    private func labeledToggle(
        title: String,
        label: String,
        isOn: Binding<Bool>
    ) -> some View {
        HStack(spacing: 14) {
            settingsLabel(title)

            Toggle(label, isOn: isOn)
                .toggleStyle(.checkbox)
                .foregroundStyle(.white.opacity(0.86))
        }
    }

    private func labeledSlider(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double
    ) -> some View {
        HStack(spacing: 18) {
            settingsLabel(title)

            Slider(value: value, in: range, step: step)
                .frame(maxWidth: 360)

            Text(valueText)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.white.opacity(0.82))
                .monospacedDigit()
                .frame(width: 88, alignment: .leading)
        }
    }

    private func segmentedSetting<Value: Hashable & Identifiable>(
        title: String,
        selection: Binding<Value>,
        values: [Value],
        label: @escaping (Value) -> String
    ) -> some View {
        HStack(spacing: 18) {
            settingsLabel(title)

            Picker("", selection: selection) {
                ForEach(values) { value in
                    Text(label(value)).tag(value)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 560)
        }
    }

    private func lowAlertDraftBinding(for symbol: String) -> Binding<String> {
        Binding(
            get: { lowAlertDrafts[symbol] ?? store.lowPriceAlertInput(for: symbol) },
            set: { lowAlertDrafts[symbol] = $0 }
        )
    }

    private func highAlertDraftBinding(for symbol: String) -> Binding<String> {
        Binding(
            get: { highAlertDrafts[symbol] ?? store.highPriceAlertInput(for: symbol) },
            set: { highAlertDrafts[symbol] = $0 }
        )
    }

    private func saveLowAlert(for symbol: String) {
        let value = lowAlertDrafts[symbol] ?? store.lowPriceAlertInput(for: symbol)
        guard store.updateLowPriceAlert(for: symbol, thresholdText: value) else { return }
        lowAlertDrafts[symbol] = store.lowPriceAlertInput(for: symbol)
    }

    private func saveHighAlert(for symbol: String) {
        let value = highAlertDrafts[symbol] ?? store.highPriceAlertInput(for: symbol)
        guard store.updateHighPriceAlert(for: symbol, thresholdText: value) else { return }
        highAlertDrafts[symbol] = store.highPriceAlertInput(for: symbol)
    }

    private func clearLowAlert(for symbol: String) {
        guard store.updateLowPriceAlert(for: symbol, thresholdText: "") else { return }
        lowAlertDrafts[symbol] = ""
    }

    private func clearHighAlert(for symbol: String) {
        guard store.updateHighPriceAlert(for: symbol, thresholdText: "") else { return }
        highAlertDrafts[symbol] = ""
    }

    private func lowAlertStatus(for item: ExtraBarItem) -> String {
        guard let threshold = item.lowPriceAlert else { return "未设置低于阈值提醒" }
        let thresholdText = NSDecimalNumber(decimal: threshold).stringValue
        if item.lowPriceAlertTriggered {
            return "低于 \(thresholdText) 已触发（一次性）"
        }
        return "低于 \(thresholdText) 待触发（一次性）"
    }

    private func highAlertStatus(for item: ExtraBarItem) -> String {
        guard let threshold = item.highPriceAlert else { return "未设置高于阈值提醒" }
        let thresholdText = NSDecimalNumber(decimal: threshold).stringValue
        if item.highPriceAlertTriggered {
            return "高于 \(thresholdText) 已触发（一次性）"
        }
        return "高于 \(thresholdText) 待触发（一次性）"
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
