import Foundation
import NotchCatCore

@MainActor
final class PlanStore: ObservableObject {
    @Published private(set) var state = NotchCatState()
    @Published var error: String?
    @Published private(set) var isReachable = true

    private let client = DaemonClient()
    private let unreachable = "Can't reach Notch Cat's background service."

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
            isReachable = true
            state = response.state
            error = response.error
            return response
        } catch {
            isReachable = false
            self.error = unreachable
            return nil
        }
    }

    func refresh() async {
        do {
            state = try await client.send(.state).state
            isReachable = true

            if error == unreachable {
                error = nil
            }
        } catch {
            isReachable = false
            self.error = unreachable
        }
    }
}
