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

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        let now = Date()

        if let breakEndsAt = model.breakEndsAt, breakEndsAt <= now {
            model.endBreak()
            Notifications.post(title: "Break’s over", body: "Back to it.")
        }

        advanceTowardBreak(now: now)
        updateSchedule(now: now)

        guard now.timeIntervalSince(lastRefresh) >= 60 else { return }
        lastRefresh = now

        Task {
            await store.refresh()
            setBaselineIfNeeded(now: now)
        }
    }

    private func advanceTowardBreak(now: Date) {
        guard model.breakEndsAt == nil, store.anyPlanOn, let remaining = focusUntilBreak(now: now) else {
            model.clearBreakWarning()
            return
        }

        if remaining <= 0 {
            model.startBreak()
        } else if remaining <= 60 {
            model.warnBreak(startingAt: now.addingTimeInterval(remaining))
        } else {
            model.clearBreakWarning()
        }
    }

    private func focusUntilBreak(now: Date) -> TimeInterval? {
        guard let baseline = focusAtLastBreak else { return nil }

        return Self.focusBeforeBreak - (store.state.focus.total(at: now) - baseline)
    }

    private func setBaselineIfNeeded(now: Date) {
        let focus = store.state.focus.total(at: now)

        if focusAtLastBreak == nil || focus < focusAtLastBreak! {
            focusAtLastBreak = focus
        }
    }

    private func updateSchedule(now: Date) {
        var minutes: Int?

        if model.breakEndsAt == nil, store.anyPlanOn, let remaining = focusUntilBreak(now: now) {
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
