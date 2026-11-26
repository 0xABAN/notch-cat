import Foundation

public struct BlockedApp: Codable, Hashable, Sendable {
    public var bundleID: String
    public var name: String
    public var path: String

    public init(bundleID: String, name: String, path: String) {
        self.bundleID = bundleID
        self.name = name
        self.path = path
    }
}

public struct Plan: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var domains: [String]
    public var apps: [BlockedApp]
    public var isOn: Bool
    public var stopsAt: Date?

    public init(name: String, domains: [String] = [], apps: [BlockedApp] = []) {
        self.id = UUID()
        self.name = name
        self.domains = domains
        self.apps = apps
        self.isOn = false
        self.stopsAt = nil
    }
}
