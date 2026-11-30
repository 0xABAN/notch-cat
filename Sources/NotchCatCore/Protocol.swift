import Foundation

public enum NotchCatPaths {
    public static let machService = "com.notchcat.daemon"
    public static let stateURL = URL(fileURLWithPath: "/Library/Application Support/Notch Cat/state.json")
    public static let breakURL = URL.applicationSupportDirectory.appending(path: "Notch Cat/break.json")
    public static let hostsURL = URL(fileURLWithPath: "/private/etc/hosts")
}

public struct BreakSchedule: Codable, Sendable {
    public var nextBreakAt: Date?

    public init(nextBreakAt: Date?) {
        self.nextBreakAt = nextBreakAt
    }
}

public enum Request: Codable, Sendable {
    case state
    case createPlan(name: String)
    case updatePlan(Plan)
    case deletePlan(UUID)
    case turnOn(UUID)
    case requestChallenge(UUID)
    case confirmStop(UUID, typed: String)
    case cancelStop(UUID)
    case endBreak
}

public struct Response: Codable, Sendable {
    public var state: NotchCatState
    public var challenge: String?
    public var error: String?

    public init(state: NotchCatState, challenge: String? = nil, error: String? = nil) {
        self.state = state
        self.challenge = challenge
        self.error = error
    }
}

@objc public protocol NotchCatDaemonXPC {
    func handle(_ request: Data, reply: @escaping (Data) -> Void)
}
