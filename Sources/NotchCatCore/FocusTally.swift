import Foundation

public struct FocusTally: Codable, Equatable, Sendable {
    public var day = Date.distantPast
    public var seconds: TimeInterval = 0
    public var runningSince: Date?

    public init() {}

    public func total(at now: Date, calendar: Calendar = .current) -> TimeInterval {
        let today = calendar.startOfDay(for: now)
        let banked = day == today ? seconds : 0
        let running = runningSince.map { now.timeIntervalSince(max($0, today)) } ?? 0

        return banked + max(running, 0)
    }

    public mutating func bank(awakeUntil: Date?, resumeAt now: Date) {
        guard let start = runningSince else { return }

        if let awakeUntil {
            seconds += max(awakeUntil.timeIntervalSince(start), 0)
        }

        runningSince = now
    }

    public mutating func update(anyPlanOn: Bool, now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)

        if day != today {
            day = today
            seconds = 0
            runningSince = runningSince.map { max($0, today) }
        }

        if anyPlanOn, runningSince == nil {
            runningSince = now
        }

        if !anyPlanOn, let start = runningSince {
            seconds += now.timeIntervalSince(start)
            runningSince = nil
        }
    }
}
