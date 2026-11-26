import AppKit
import NotchCatCore

enum InstalledApps {
    static let all: [BlockedApp] = {
        let folders = [
            "/Applications",
            "/Applications/Utilities",
            "/System/Applications",
            "/System/Applications/Utilities",
            NSHomeDirectory() + "/Applications",
        ]

        let apps = folders.flatMap { folder -> [BlockedApp] in
            let names = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []

            return names.filter { $0.hasSuffix(".app") }.compactMap { name in
                let path = "\(folder)/\(name)"
                guard let bundleID = Bundle(path: path)?.bundleIdentifier, bundleID != NotchCatState.notchCatBundleID else { return nil }

                return BlockedApp(bundleID: bundleID, name: FileManager.default.displayName(atPath: path).replacingOccurrences(of: ".app", with: ""), path: path)
            }
        }

        return apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }()

    static func icon(for app: BlockedApp) -> NSImage {
        NSWorkspace.shared.icon(forFile: app.path)
    }
}
