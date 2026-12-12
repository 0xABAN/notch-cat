import Foundation

public enum NotchCatError: LocalizedError, Equatable {
    case planNotFound
    case planIsOn
    case planIsOff
    case cannotLoosen
    case alreadyStopping
    case wrongChallenge
    case cannotBlockItself

    public var errorDescription: String? {
        switch self {
        case .planNotFound: "That plan no longer exists."
        case .planIsOn: "Turn the plan off first."
        case .planIsOff: "That plan is already off."
        case .cannotLoosen: "A plan that's on can only be tightened."
        case .alreadyStopping: "This plan is already stopping."
        case .wrongChallenge: "That didn't match. Try again."
        case .cannotBlockItself: "Notch Cat can't block itself."
        }
    }
}

public struct NotchCatState: Codable, Equatable, Sendable {
    public static let stopDelay: TimeInterval = 10 * 60
    public static let challengeLength = 25
    public static let notchCatBundleID = "com.notchcat.app"
    public static let activityMonitorBundleID = "com.apple.ActivityMonitor"
    public static let otherBrowserBundleIDs: Set<String> = [
        "com.apple.Safari",
        "org.mozilla.firefox",
        "company.thebrowser.Browser",
        "com.brave.Browser",
        "com.microsoft.edgemac",
        "com.operasoftware.Opera",
        "com.vivaldi.Vivaldi",
        "app.zen-browser.zen",
    ]
    public static let focusBeforeBreak: TimeInterval = 50 * 60
    public static let breakLength: TimeInterval = 5 * 60
    public static let dailyOnHour = 7

    public var plans: [Plan] = []
    public var focus = FocusTally()
    public var breakEndsAt: Date?
    public var focusAtLastBreak: TimeInterval?
    public var lastDailyOn: Date?

    public init(plans: [Plan] = []) {
        self.plans = plans
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        plans = try container.decode([Plan].self, forKey: .plans)
        focus = try container.decodeIfPresent(FocusTally.self, forKey: .focus) ?? FocusTally()
        breakEndsAt = try container.decodeIfPresent(Date.self, forKey: .breakEndsAt)
        focusAtLastBreak = try container.decodeIfPresent(TimeInterval.self, forKey: .focusAtLastBreak)
        lastDailyOn = try container.decodeIfPresent(Date.self, forKey: .lastDailyOn)
    }

    public var blockedDomains: [String] {
        guard breakEndsAt == nil else { return [] }

        return Array(Set(plans.filter(\.isOn).flatMap(\.domains))).sorted()
    }

    public var blockedBundleIDs: Set<String> {
        let onPlans = plans.filter(\.isOn)
        guard !onPlans.isEmpty else { return [] }
        guard breakEndsAt == nil else { return [Self.activityMonitorBundleID] }

        return Set(onPlans.flatMap(\.apps).map(\.bundleID))
            .union([Self.activityMonitorBundleID])
            .union(onPlans.contains { !$0.domains.isEmpty } ? Self.otherBrowserBundleIDs : [])
    }

    public func focusUntilBreak(at now: Date) -> TimeInterval? {
        guard breakEndsAt == nil, plans.contains(where: \.isOn), let focusAtLastBreak else { return nil }

        return Self.focusBeforeBreak - (focus.total(at: now) - focusAtLastBreak)
    }

    public mutating func advanceBreaks(now: Date) {
        let focusNow = focus.total(at: now)

        if let breakEndsAt, breakEndsAt <= now {
            self.breakEndsAt = nil
            focusAtLastBreak = focusNow
            return
        }

        guard breakEndsAt == nil else { return }

        guard let focusAtLastBreak, focusNow >= focusAtLastBreak else {
            focusAtLastBreak = focusNow
            return
        }

        if let remaining = focusUntilBreak(at: now), remaining <= 0 {
            breakEndsAt = now.addingTimeInterval(Self.breakLength)
        }
    }

    public mutating func endBreak(now: Date) {
        guard breakEndsAt != nil else { return }

        breakEndsAt = nil
        focusAtLastBreak = focus.total(at: now)
    }

    public mutating func createPlan(name: String) -> Plan {
        let plan = Plan(name: name)
        plans.append(plan)
        return plan
    }

    public mutating func update(_ edited: Plan) throws {
        let index = try indexOf(edited.id)
        let current = plans[index]

        var cleaned = edited
        cleaned.isOn = current.isOn
        cleaned.stopsAt = current.stopsAt
        cleaned.domains = unique(edited.domains.compactMap(Domain.normalize), by: \.self)
        cleaned.apps = unique(edited.apps, by: \.bundleID)

        if cleaned.apps.contains(where: { $0.bundleID == Self.notchCatBundleID }) {
            throw NotchCatError.cannotBlockItself
        }

        if current.isOn {
            let keepsName = cleaned.name == current.name
            let keepsDomains = Set(cleaned.domains).isSuperset(of: current.domains)
            let keepsApps = Set(cleaned.apps.map(\.bundleID)).isSuperset(of: current.apps.map(\.bundleID))

            guard keepsName, keepsDomains, keepsApps else { throw NotchCatError.cannotLoosen }
        }

        plans[index] = cleaned
    }

    public mutating func deletePlan(_ id: UUID) throws {
        let index = try indexOf(id)
        guard !plans[index].isOn else { throw NotchCatError.planIsOn }

        plans.remove(at: index)
    }

    public mutating func turnAllOnEachMorning(now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)

        guard let lastDailyOn else {
            self.lastDailyOn = today
            return
        }

        let morning = calendar.date(bySettingHour: Self.dailyOnHour, minute: 0, second: 0, of: now)!
        guard lastDailyOn < today, now >= morning else { return }

        self.lastDailyOn = today

        for index in plans.indices {
            plans[index].isOn = true
            plans[index].stopsAt = nil
        }
    }

    public mutating func turnOn(_ id: UUID) throws {
        let index = try indexOf(id)
        plans[index].isOn = true
    }

    public mutating func confirmStop(_ id: UUID, typed: String, challenge: String?, now: Date) throws {
        let index = try indexOf(id)
        guard plans[index].isOn else { throw NotchCatError.planIsOff }
        guard plans[index].stopsAt == nil else { throw NotchCatError.alreadyStopping }
        guard let challenge, typed == challenge else { throw NotchCatError.wrongChallenge }

        plans[index].stopsAt = now.addingTimeInterval(Self.stopDelay)
    }

    public mutating func cancelStop(_ id: UUID) throws {
        let index = try indexOf(id)
        plans[index].stopsAt = nil
    }

    public mutating func finishStops(now: Date) -> Bool {
        var changed = false

        for index in plans.indices {
            guard let stopsAt = plans[index].stopsAt, stopsAt <= now else { continue }

            plans[index].isOn = false
            plans[index].stopsAt = nil
            changed = true
        }

        return changed
    }

    public mutating func updateFocus(now: Date) {
        focus.update(anyPlanOn: plans.contains(where: \.isOn), now: now)
    }

    public static func makeChallenge() -> String {
        let alphabet = Array("abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#$%^&*-_=+?/")
        return String((0..<challengeLength).map { _ in alphabet.randomElement()! })
    }

    private func indexOf(_ id: UUID) throws -> Int {
        guard let index = plans.firstIndex(where: { $0.id == id }) else { throw NotchCatError.planNotFound }
        return index
    }

    private func unique<T, Key: Hashable>(_ items: [T], by key: (T) -> Key) -> [T] {
        var seen = Set<Key>()
        return items.filter { seen.insert(key($0)).inserted }
    }
}
