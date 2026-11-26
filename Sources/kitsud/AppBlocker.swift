import Darwin
import Foundation

final class AppBlocker {
    private var bundleIDs: [String: String] = [:]
    private var terminated: Set<pid_t> = []

    func enforce(_ blocked: Set<String>) {
        guard !blocked.isEmpty else {
            terminated.removeAll()
            return
        }

        var seen = Set<pid_t>()

        for pid in allPIDs() {
            guard
                let path = executablePath(of: pid),
                let id = bundleID(containing: path),
                blocked.contains(id)
            else { continue }

            kill(pid, terminated.contains(pid) ? SIGKILL : SIGTERM)

            seen.insert(pid)
            terminated.insert(pid)
        }

        terminated.formIntersection(seen)
    }

    private func allPIDs() -> [pid_t] {
        let estimate = proc_listallpids(nil, 0)
        var pids = [pid_t](repeating: 0, count: Int(estimate) + 64)

        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        return Array(pids.prefix(Int(max(count, 0))))
    }

    private func executablePath(of pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return nil }

        return String(cString: buffer)
    }

    private func bundleID(containing executablePath: String) -> String? {
        guard let appEnd = executablePath.range(of: ".app/") else { return nil }

        let appPath = String(executablePath[..<appEnd.lowerBound]) + ".app"

        if let cached = bundleIDs[appPath] {
            return cached
        }

        let id = Bundle(path: appPath)?.bundleIdentifier
        bundleIDs[appPath] = id
        return id
    }
}
