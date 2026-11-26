import Foundation
import NotchCatCore

@MainActor
final class DaemonClient {
    private var connection: NSXPCConnection?

    func send(_ request: Request) async throws -> Response {
        let data = try JSONEncoder().encode(request)
        let connection = currentConnection()

        return try await withCheckedThrowingContinuation { continuation in
            let proxy = connection.remoteObjectProxyWithErrorHandler { error in
                continuation.resume(throwing: error)
            } as! NotchCatDaemonXPC

            proxy.handle(data) { reply in
                continuation.resume(with: Result { try JSONDecoder().decode(Response.self, from: reply) })
            }
        }
    }

    private func currentConnection() -> NSXPCConnection {
        if let connection {
            return connection
        }

        let connection = NSXPCConnection(machServiceName: NotchCatPaths.machService, options: .privileged)
        connection.remoteObjectInterface = NSXPCInterface(with: NotchCatDaemonXPC.self)
        connection.invalidationHandler = { [weak self] in
            Task { @MainActor in self?.connection = nil }
        }
        connection.resume()

        self.connection = connection
        return connection
    }
}
