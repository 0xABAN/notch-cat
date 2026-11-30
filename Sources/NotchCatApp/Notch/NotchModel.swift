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
    static let breakLength: TimeInterval = 5 * 60
    static let breakWing: CGFloat = 46

    @Published var isOpen = false
    @Published var route = Route.plans
    @Published var notchSize = CGSize(width: 185, height: 32)
    @Published var hasNotch = true
    @Published private(set) var breakEndsAt: Date?
    @Published var minutesUntilBreak: Int?

    var closedSize: CGSize {
        CGSize(width: notchSize.width + (breakEndsAt == nil ? 0 : Self.breakWing * 2), height: notchSize.height)
    }

    func startBreak() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            breakEndsAt = Date().addingTimeInterval(Self.breakLength)
        }
    }

    func endBreak() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            breakEndsAt = nil
        }
    }

    func go(_ route: Route) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            self.route = route
        }
    }
}
