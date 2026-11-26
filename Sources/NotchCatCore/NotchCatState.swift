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

    public var plans: [Plan] = []
    public var focus = FocusTally()

    public init(plans: [Plan] = []) {
        self.plans = plans
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        plans = try container.decode([Plan].self, forKey: .plans)
        focus = try container.decodeIfPresent(FocusTally.self, forKey: .focus) ?? FocusTally()
    }

    public var blockedDomains: [String] {
        Array(Set(plans.filter(\.isOn).flatMap(\.domains))).sorted()
    }

    public var blockedBundleIDs: Set<String> {
        let onPlans = plans.filter(\.isOn)
        guard !onPlans.isEmpty else { return [] }

        return Set(onPlans.flatMap(\.apps).map(\.bundleID)).union([Self.activityMonitorBundleID])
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
