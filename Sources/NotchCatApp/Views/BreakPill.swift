import SwiftUI

struct BreakPill: View {
    let endsAt: Date
    let notchSize: CGSize
    let color: Color

    static let breakColor = Color(hex: 0x7EE2A8)
    static let warningColor = Color(hex: 0xF5D76E)

    var body: some View {
        HStack(spacing: 0) {
            bars
                .frame(width: NotchModel.breakWing)

            Color.clear
                .frame(width: notchSize.width)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                DotMatrixText(text: remaining(at: context.date), dot: 1.5, color: color)
            }
            .frame(width: NotchModel.breakWing)
        }
        .frame(height: notchSize.height)
    }

    private var bars: some View {
        TimelineView(.animation) { context in
            let time = context.date.timeIntervalSinceReferenceDate

            HStack(spacing: 2) {
                ForEach(0..<3) { index in
                    Capsule()
                        .fill(color)
                        .frame(width: 2.5, height: 4 + 7 * abs(sin(time * 3 + Double(index) * 1.3)))
                }
            }
        }
    }

    private func remaining(at now: Date) -> String {
        let seconds = max(0, Int(endsAt.timeIntervalSince(now).rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
