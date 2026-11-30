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
    static let breakWing: CGFloat = 46

    @Published var isOpen = false
    @Published var route = Route.plans
    @Published var notchSize = CGSize(width: 185, height: 32)
    @Published var hasNotch = true
    @Published private(set) var breakEndsAt: Date?
    @Published private(set) var breakStartsAt: Date?
    @Published var minutesUntilBreak: Int?

    var closedSize: CGSize {
        CGSize(width: notchSize.width + (showsBreakPill ? Self.breakWing * 2 : 0), height: notchSize.height)
    }

    var showsBreakPill: Bool {
        breakEndsAt != nil || breakStartsAt != nil
    }

    func showBreak(endingAt date: Date?) {
        guard date != breakEndsAt else { return }

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            if date != nil {
                breakStartsAt = nil
            }

            breakEndsAt = date
        }
    }

    func warnBreak(startingAt date: Date) {
        guard abs((breakStartsAt ?? .distantPast).timeIntervalSince(date)) > 1 else { return }

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            breakStartsAt = date
        }
    }

    func clearBreakWarning() {
        guard breakStartsAt != nil else { return }

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            breakStartsAt = nil
        }
    }

    func go(_ route: Route) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            self.route = route
        }
    }
}
