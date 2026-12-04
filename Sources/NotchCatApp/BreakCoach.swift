import Foundation
import NotchCatCore

@MainActor
final class BreakCoach {
    private let model: NotchModel
    private let store: PlanStore

    private var timer: Timer?
    private var lastRefresh = Date.distantPast
    private var shownBreakEndsAt: Date?

    init(model: NotchModel, store: PlanStore) {
        self.model = model
        self.store = store

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        let now = Date()

        if now.timeIntervalSince(lastRefresh) >= 2 {
            lastRefresh = now
            Task { await store.refresh() }
        }

        let state = store.state

        if let shownBreakEndsAt, state.breakEndsAt == nil, shownBreakEndsAt <= now {
            Notifications.post(title: "Break’s over", body: "Back to it.")
        }

        if shownBreakEndsAt == nil, let breakEndsAt = state.breakEndsAt, breakEndsAt.timeIntervalSince(now) > NotchCatState.breakLength - 10 {
            Notifications.post(title: "Break time", body: "50 minutes of focus. Everything’s unblocked for 5 minutes.")
        }

        shownBreakEndsAt = state.breakEndsAt
        model.showBreak(endingAt: state.breakEndsAt)

        let remaining = state.focusUntilBreak(at: now)

        if let remaining, remaining <= 60 {
            model.warnBreak(startingAt: now.addingTimeInterval(max(remaining, 0)))
        } else {
            model.clearBreakWarning()
        }

        updateSchedule(now: now, remaining: remaining)
    }

    private func updateSchedule(now: Date, remaining: TimeInterval?) {
        let minutes = remaining.map { max(1, Int(($0 / 60).rounded(.up))) }

        guard minutes != model.minutesUntilBreak else { return }
        model.minutesUntilBreak = minutes

        let schedule = BreakSchedule(nextBreakAt: minutes.map { now.addingTimeInterval(Double($0) * 60) })
        try! FileManager.default.createDirectory(at: NotchCatPaths.breakURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! JSONEncoder().encode(schedule).write(to: NotchCatPaths.breakURL, options: .atomic)
    }
}
