import AppKit
import SwiftUI
import FactoryKit

@MainActor
final class ExtraBarWindowController {
    static let shared = ExtraBarWindowController()

    private var panel: NSPanel?
    private var hostingView: ExtraBarHostingView?
    private var screenObserver: NSObjectProtocol?
    private var lastAutoHiddenState = false
    private var isLayoutRefreshQueued = false

    private init() {}

    func show(store: AppStore) {
        if panel == nil {
            makePanel(store: store)
        } else {
            hostingView?.rootView = ExtraBarFloatingTickerView(store: store)
        }

        setVisible(store.extraBarConfiguration.isEnabled)
        applyPreferences(from: store)
    }

    func setVisible(_ isVisible: Bool) {
        guard let panel else { return }

        if isVisible {
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    func applyPreferences(from store: AppStore) {
        guard let panel else { return }

        let preferences = store.preferencesStore.windowPreferences
        let behavior: NSWindow.CollectionBehavior = preferences.displaysOnAllDesktops
            ? [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            : [.fullScreenAuxiliary, .ignoresCycle]
        panel.collectionBehavior = behavior

        Container.shared.extraBarScheduler().scheduleLayoutHeartbeat(
            pattern: preferences.autoHidesWhenMouseIsClose ? preferences.refreshCronPattern : nil
        ) { [weak self, weak store] in
            guard let store else { return }
            self?.updateAutoHide(preferences: store.preferencesStore.windowPreferences)
        }

        refreshLayout()
        updateAutoHide(preferences: preferences)
    }

    func refreshLayout() {
        guard !isLayoutRefreshQueued else { return }
        isLayoutRefreshQueued = true
        DispatchQueue.main.async { [weak self] in
            self?.isLayoutRefreshQueued = false
            self?.resizeAndPosition()
        }
    }

    private func makePanel(store: AppStore) {
        let hostingView = ExtraBarHostingView(
            rootView: ExtraBarFloatingTickerView(store: store)
        )

        let panel = NonActivatingPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.contentView = hostingView
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isFloatingPanel = true
        panel.isOpaque = false
        panel.level = .statusBar
        panel.titleVisibility = .hidden

        self.panel = panel
        self.hostingView = hostingView
        observeScreenChanges()
    }

    private func observeScreenChanges() {
        guard screenObserver == nil else { return }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshLayout()
            }
        }
    }

    private func resizeAndPosition() {
        guard let panel, let hostingView else { return }
        guard let screen = NSScreen.main ?? panel.screen ?? NSScreen.screens.first else { return }

        let visibleFrame = screen.visibleFrame
        let naturalSize = hostingView.fittingSize
        let preferences = hostingView.rootView.store.preferencesStore.windowPreferences
        let screenMaxWidth = max(260, visibleFrame.width - 24)
        let configuredMaxWidth = preferences.limitsBarWidth ? min(preferences.maxWidth, screenMaxWidth) : screenMaxWidth
        let width = min(max(naturalSize.width, 260), configuredMaxWidth)
        let height = max(CGFloat(preferences.barHeight + 8), 28)
        let x = xPosition(for: width, in: visibleFrame, alignment: preferences.alignment)
        let y = yPosition(for: height, in: visibleFrame, position: preferences.position)
        let frame = NSRect(
            x: x,
            y: y,
            width: width,
            height: height
        ).integral

        guard !panel.frame.isApproximatelyEqual(to: frame) else { return }
        panel.setFrame(frame, display: true, animate: false)
    }

    private func updateAutoHide(preferences: ExtraBarWindowPreferences) {
        guard let panel else { return }
        guard preferences.autoHidesWhenMouseIsClose else {
            setPanelAlpha(1, animated: lastAutoHiddenState, duration: preferences.animationDuration)
            lastAutoHiddenState = false
            return
        }

        let mouse = NSEvent.mouseLocation
        let expandedFrame = panel.frame.insetBy(
            dx: -preferences.hideDistance,
            dy: -preferences.hideDistance
        )
        let triggerIsPressed = NSEvent.modifierFlags.contains(preferences.triggerKey.eventModifierFlag)
        let shouldHide = expandedFrame.contains(mouse) && !triggerIsPressed

        guard shouldHide != lastAutoHiddenState else { return }
        lastAutoHiddenState = shouldHide
        setPanelAlpha(shouldHide ? 0.08 : 1, animated: true, duration: preferences.animationDuration)
    }

    private func setPanelAlpha(_ alpha: CGFloat, animated: Bool, duration: Double) {
        guard let panel else { return }

        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = duration
                panel.animator().alphaValue = alpha
            }
        } else {
            panel.alphaValue = alpha
        }
    }

    private func xPosition(
        for width: CGFloat,
        in visibleFrame: NSRect,
        alignment: ExtraBarAlignment
    ) -> CGFloat {
        switch alignment {
        case .left:
            visibleFrame.minX
        case .center:
            visibleFrame.midX - width / 2
        case .right:
            visibleFrame.maxX - width
        }
    }

    private func yPosition(
        for height: CGFloat,
        in visibleFrame: NSRect,
        position: ExtraBarPosition
    ) -> CGFloat {
        switch position {
        case .top:
            visibleFrame.maxY - height
        case .bottom:
            visibleFrame.minY
        }
    }
}

private extension ExtraBarTriggerKey {
    var eventModifierFlag: NSEvent.ModifierFlags {
        switch self {
        case .shift:
            .shift
        case .control:
            .control
        case .command:
            .command
        case .option:
            .option
        }
    }
}

private final class NonActivatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private final class ExtraBarHostingView: NSHostingView<ExtraBarFloatingTickerView> {
}

private extension NSRect {
    func isApproximatelyEqual(to other: NSRect) -> Bool {
        abs(origin.x - other.origin.x) < 0.5
            && abs(origin.y - other.origin.y) < 0.5
            && abs(size.width - other.size.width) < 0.5
            && abs(size.height - other.size.height) < 0.5
    }
}
