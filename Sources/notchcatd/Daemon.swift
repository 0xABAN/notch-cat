import Foundation
import NotchCatCore

final class Daemon: NSObject, NSXPCListenerDelegate, NotchCatDaemonXPC {
    private let queue = DispatchQueue(label: "com.notchcat.daemon")
    private let listener = NSXPCListener(machServiceName: NotchCatPaths.machService)
    private let appBlocker = AppBlocker()

    private var state = Daemon.loadState()
    private var challenges: [UUID: String] = [:]
    private var timer: DispatchSourceTimer?
    private var lastTick: Date?
    private var lastSave = Date.distantPast

    func start() {
        saveState()

        listener.delegate = self
        listener.resume()

        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: 1)
        timer.setEventHandler { [weak self] in self?.tick() }
        timer.resume()

        self.timer = timer
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        connection.exportedInterface = NSXPCInterface(with: NotchCatDaemonXPC.self)
        connection.exportedObject = self
        connection.resume()
        return true
    }

    func handle(_ data: Data, reply: @escaping (Data) -> Void) {
        queue.async {
            let response: Response

            do {
                let request = try JSONDecoder().decode(Request.self, from: data)
                response = try self.perform(request)
            } catch {
                response = Response(state: self.state, error: error.localizedDescription)
            }

            reply(try! JSONEncoder().encode(response))
        }
    }

    private func perform(_ request: Request) throws -> Response {
        let before = state
        var challenge: String?

        switch request {
        case .state:
            break

        case .createPlan(let name):
            _ = state.createPlan(name: name)

        case .updatePlan(let plan):
            try state.update(plan)

        case .deletePlan(let id):
            try state.deletePlan(id)

        case .turnOn(let id):
            try state.turnOn(id)

        case .requestChallenge(let id):
            challenge = NotchCatState.makeChallenge()
            challenges[id] = challenge

        case .confirmStop(let id, let typed):
            defer { challenges[id] = nil }
            try state.confirmStop(id, typed: typed, challenge: challenges[id], now: Date())

        case .cancelStop(let id):
            try state.cancelStop(id)

        case .endBreak:
            state.endBreak(now: Date())
        }

        state.updateFocus(now: Date())

        if state != before {
            saveState()
            enforce()
        }

        return Response(state: state, challenge: challenge)
    }

    private func tick() {
        let before = state
        let now = Date()

        _ = state.finishStops(now: now)
        tallyFocus(now: now)
        state.advanceBreaks(now: now)

        if state.plans != before.plans || state.breakEndsAt != before.breakEndsAt || now.timeIntervalSince(lastSave) >= 60 {
            saveState()
        }

        enforce()
    }

    private func tallyFocus(now: Date) {
        let wasAwake = lastTick.map { now.timeIntervalSince($0) < 5 } ?? false

        state.focus.bank(awakeUntil: wasAwake ? now : lastTick, resumeAt: now)
        state.updateFocus(now: now)

        lastTick = now
    }

    private func enforce() {
        appBlocker.enforce(state.blockedBundleIDs)

        let current = try! String(contentsOf: NotchCatPaths.hostsURL, encoding: .utf8)
        let wanted = Hosts.apply(domains: state.blockedDomains, to: current)
        guard wanted != current else { return }

        try! wanted.write(to: NotchCatPaths.hostsURL, atomically: true, encoding: .utf8)
        flushDNS()
    }

    private func flushDNS() {
        for (tool, arguments) in [("/usr/bin/dscacheutil", ["-flushcache"]), ("/usr/bin/killall", ["-HUP", "mDNSResponder"])] {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: tool)
            process.arguments = arguments
            try? process.run()
            process.waitUntilExit()
        }
    }

    private func saveState() {
        let url = NotchCatPaths.stateURL
        try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! JSONEncoder().encode(state).write(to: url, options: .atomic)
        lastSave = Date()
    }

    private static func loadState() -> NotchCatState {
        guard let data = try? Data(contentsOf: NotchCatPaths.stateURL) else { return NotchCatState.defaults }

        return try! JSONDecoder().decode(NotchCatState.self, from: data)
    }
}
