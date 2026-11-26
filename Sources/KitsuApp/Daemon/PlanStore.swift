import Foundation
import KitsuCore

@MainActor
final class PlanStore: ObservableObject {
    @Published private(set) var state = KitsuState()
    @Published var error: String?

    private let client = DaemonClient()
    private let unreachable = "Can't reach Kitsu's background service."

    var anyPlanOn: Bool {
        state.plans.contains(where: \.isOn)
    }

    func plan(_ id: UUID) -> Plan? {
        state.plans.first { $0.id == id }
    }

    @discardableResult
    func send(_ request: Request) async -> Response? {
        do {
            let response = try await client.send(request)
            state = response.state
            error = response.error
            return response
        } catch {
            self.error = unreachable
            return nil
        }
    }

    func refresh() async {
        do {
            state = try await client.send(.state).state

            if error == unreachable {
                error = nil
            }
        } catch {
            self.error = unreachable
        }
    }
}
