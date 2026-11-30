import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = PlanStore()
    private var notch: NotchController?
    private var hotkey: Hotkey?
    private var blockedAppNotifier: BlockedAppNotifier?
    private var breakCoach: BreakCoach?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let notch = NotchController(store: store)

        self.notch = notch
        self.hotkey = Hotkey { notch.toggle() }
        self.blockedAppNotifier = BlockedAppNotifier(store: store)
        self.breakCoach = BreakCoach(model: notch.model, store: store)

        Notifications.requestPermission()

        Task { await store.refresh() }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        store.anyPlanOn ? .terminateCancel : .terminateNow
    }
}
