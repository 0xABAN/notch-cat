import SwiftUI

enum Route: Equatable {
    case plans
    case edit(UUID)
    case stop(UUID)
}

@MainActor
final class NotchModel: ObservableObject {
    static let openSize = CGSize(width: 760, height: 330)
    nonisolated static let earRadius: CGFloat = 10

    @Published var isOpen = false
    @Published var route = Route.plans
    @Published var notchSize = CGSize(width: 185, height: 32)
    @Published var hasNotch = true

    func go(_ route: Route) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            self.route = route
        }
    }
}
