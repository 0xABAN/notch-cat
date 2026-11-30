import Combine
import AppKit
import SwiftUI

final class NotchPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)

        level = .mainMenu + 3
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        isMovable = false
    }

    override var canBecomeKey: Bool { true }
}

final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class NotchController {
    private static let closeDistance: CGFloat = 150

    let model = NotchModel()
    private let store: PlanStore
    private let panel = NotchPanel()
    private var outsideClickMonitor: Any?
    private var breakObserver: AnyCancellable?
    private var pointerTimer: Timer?
    private var pointerHasEntered = false
    private var hoverTicks = 0
    private var hoverArmed = true

    init(store: PlanStore) {
        self.store = store

        let root = NotchView(model: model, store: store, onOpen: { [weak self] in self?.open() }, onClose: { [weak self] in self?.close() })
        panel.contentView = FirstClickHostingView(rootView: root)

        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.layout() }
        }

        layout()

        let breakChanges = model.$breakEndsAt.dropFirst().map { _ in () }
            .merge(with: model.$breakStartsAt.dropFirst().map { _ in () })

        breakObserver = breakChanges.receive(on: DispatchQueue.main).sink { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }

                let delay: TimeInterval = self.model.showsBreakPill ? 0 : 0.5

                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    MainActor.assumeIsolated {
                        guard !self.model.isOpen else { return }
                        self.placePanel(open: false)
                    }
                }
            }
        }

        pointerTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.trackPointer() }
        }
    }

    func toggle() {
        model.isOpen ? close() : open()
    }

    func open() {
        guard !model.isOpen, outsideClickMonitor == nil else { return }

        layout()
        placePanel(open: true)
        panel.orderFrontRegardless()
        panel.makeKey()

        DispatchQueue.main.async { [panel] in
            panel.makeFirstResponder(nil)
        }

        panel.contentView?.layoutSubtreeIfNeeded()

        DispatchQueue.main.async { [model] in
            withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                model.isOpen = true
            }
        }

        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }

        pointerHasEntered = false

        Task { await store.refresh() }
    }

    func close() {
        guard model.isOpen else { return }

        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
        }
        outsideClickMonitor = nil

        hoverArmed = false

        panel.resignKey()

        withAnimation(.spring(response: 0.34, dampingFraction: 0.9)) {
            model.isOpen = false
        } completion: { [weak self] in
            guard let self, !self.model.isOpen else { return }

            self.model.route = .plans
            self.placePanel(open: false)
        }
    }

    private func trackPointer() {
        let pointer = NSEvent.mouseLocation
        model.isOpen ? closeIfPointerWandered(pointer) : openIfHoveringNotch(pointer)
    }

    private func openIfHoveringNotch(_ pointer: NSPoint) {
        guard model.hasNotch, let screen else { return }

        let notch = CGRect(
            x: screen.frame.midX - model.notchSize.width / 2,
            y: screen.frame.maxY - model.notchSize.height,
            width: model.notchSize.width,
            height: model.notchSize.height + 1
        )

        guard notch.contains(pointer) else {
            hoverArmed = true
            hoverTicks = 0
            return
        }

        guard hoverArmed else { return }

        hoverTicks += 1

        if hoverTicks >= 2 {
            hoverTicks = 0
            open()
        }
    }

    private func closeIfPointerWandered(_ pointer: NSPoint) {
        if panel.frame.contains(pointer) {
            pointerHasEntered = true
            return
        }

        let farAway = !panel.frame.insetBy(dx: -Self.closeDistance, dy: -Self.closeDistance).contains(pointer)

        if pointerHasEntered && farAway {
            close()
        }
    }

    private var screen: NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main
    }

    private func layout() {
        guard let screen else { return }

        let hasNotch = screen.safeAreaInsets.top > 0
        let leftWidth = screen.auxiliaryTopLeftArea?.width ?? 0
        let rightWidth = screen.auxiliaryTopRightArea?.width ?? 0

        model.hasNotch = hasNotch
        model.notchSize = hasNotch
            ? CGSize(width: screen.frame.width - leftWidth - rightWidth, height: screen.safeAreaInsets.top)
            : CGSize(width: 185, height: screen.frame.maxY - screen.visibleFrame.maxY)

        if !model.isOpen {
            placePanel(open: false)
        }
    }

    private func placePanel(open: Bool) {
        guard let screen else { return }

        if !open && !model.hasNotch {
            panel.orderOut(nil)
            return
        }

        let body = open ? NotchModel.openSize : model.closedSize

        let size = CGSize(width: body.width + NotchModel.earRadius * 2, height: body.height)
        let origin = CGPoint(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height)

        panel.setFrame(CGRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()
    }
}
