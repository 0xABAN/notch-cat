import Foundation

public enum NotchCatPaths {
    public static let machService = "com.notchcat.daemon"
    public static let stateURL = URL(fileURLWithPath: "/Library/Application Support/Notch Cat/state.json")
    public static let hostsURL = URL(fileURLWithPath: "/private/etc/hosts")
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
