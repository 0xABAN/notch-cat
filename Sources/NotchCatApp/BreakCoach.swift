import Combine
import Foundation
import NotchCatCore

@MainActor
final class BreakCoach {
    private static let focusBeforeBreak: TimeInterval = 50 * 60

    private let model: NotchModel
    private let store: PlanStore

    private var timer: Timer?
    private var breakObserver: AnyCancellable?
    private var lastRefresh = Date.distantPast
    private var focusAtLastBreak: TimeInterval?

    init(model: NotchModel, store: PlanStore) {
        self.model = model
        self.store = store

        breakObserver = model.$breakEndsAt.dropFirst().sink { [weak self] _ in
            MainActor.assumeIsolated { self?.restartFocusCount() }
        }

        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        let now = Date()

        if let breakEndsAt = model.breakEndsAt, breakEndsAt <= now {
            model.endBreak()
            Notifications.post(title: "Break’s over", body: "Back to it.")
        }

        updateSchedule(now: now)

        guard now.timeIntervalSince(lastRefresh) >= 60 else { return }
        lastRefresh = now

        Task {
            await store.refresh()
            startBreakIfDue(now: now)
        }
    }

    private func startBreakIfDue(now: Date) {
        let focus = store.state.focus.total(at: now)

        guard let baseline = focusAtLastBreak, focus >= baseline else {
            focusAtLastBreak = focus
            return
        }

        guard model.breakEndsAt == nil, store.anyPlanOn, focus - baseline >= Self.focusBeforeBreak else { return }

        model.startBreak()
        Notifications.post(title: "Break time", body: "50 minutes of focus. Step away from the screen for 5.")
    }

    private func updateSchedule(now: Date) {
        var minutes: Int?

        if model.breakEndsAt == nil, store.anyPlanOn, let baseline = focusAtLastBreak {
            let remaining = Self.focusBeforeBreak - (store.state.focus.total(at: now) - baseline)
            minutes = max(1, Int((remaining / 60).rounded(.up)))
        }

        guard minutes != model.minutesUntilBreak else { return }
        model.minutesUntilBreak = minutes

        let schedule = BreakSchedule(nextBreakAt: minutes.map { now.addingTimeInterval(Double($0) * 60) })
        try! FileManager.default.createDirectory(at: NotchCatPaths.breakURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! JSONEncoder().encode(schedule).write(to: NotchCatPaths.breakURL, options: .atomic)
    }

    private func restartFocusCount() {
        focusAtLastBreak = store.state.focus.total(at: Date())
    }
}
