import AppKit

@MainActor
final class BlockedAppNotifier {
    private let store: PlanStore

    init(store: PlanStore) {
        self.store = store

        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }

            MainActor.assumeIsolated {
                self?.notifyIfBlocked(app)
            }
        }
    }

    private func notifyIfBlocked(_ app: NSRunningApplication) {
        guard let bundleID = app.bundleIdentifier else { return }

        Task {
            await store.refresh()

            let state = store.state
            guard state.blockedBundleIDs.contains(bundleID) else { return }

            let plan = state.plans.first { $0.isOn && $0.apps.contains { $0.bundleID == bundleID } }

            Notifications.post(
                title: "\(app.localizedName ?? "That app") is blocked",
                body: plan.map { "\($0.name) is on." } ?? "A plan is on."
            )
        }
    }
}
