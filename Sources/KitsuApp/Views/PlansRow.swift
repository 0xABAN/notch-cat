import KitsuCore
import SwiftUI

struct PlansRow: View {
    @ObservedObject var store: PlanStore
    @ObservedObject var model: NotchModel

    var body: some View {
        if store.state.plans.isEmpty {
            Card(color: Theme.color(at: 0)) {
                VStack(spacing: 6) {
                    Spacer()
                    Text("No plans yet")
                        .font(.system(size: 20, weight: .semibold))
                    Text("A plan blocks websites and apps until you turn it off.")
                        .font(.system(size: 13))
                        .opacity(0.65)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            }
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(slots) { slot in
                        switch slot {
                        case .plan(let index, let plan):
                            PlanCard(plan: plan, color: Theme.color(at: index), store: store, model: model)
                                .frame(width: 236)

                        case .today:
                            TodayCard(focus: store.state.focus)
                                .frame(width: 236)
                        }
                    }
                }
            }
            .scrollClipDisabled()
        }
    }
}

private enum Slot: Identifiable {
    case plan(Int, Plan)
    case today

    var id: String {
        switch self {
        case .plan(_, let plan): plan.id.uuidString
        case .today: "today"
        }
    }
}

private extension PlansRow {
    var slots: [Slot] {
        var slots = store.state.plans.enumerated().map { Slot.plan($0, $1) }
        slots.insert(.today, at: min(2, slots.count))
        return slots
    }
}

private struct TodayCard: View {
    let focus: FocusTally

    var body: some View {
        Card(color: Theme.todayCard) {
            VStack(spacing: 0) {
                Text("Today")
                    .font(.system(size: 14, weight: .medium))
                    .padding(.horizontal, 14)
                    .frame(height: 30)
                    .background(Capsule().fill(Theme.ink.opacity(0.07)))
                    .padding(.top, 8)

                Spacer()

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    DotMatrixText(text: clock(focus.total(at: context.date)), dot: 3.2, gap: 1.6)
                }

                Text(focus.runningSince == nil ? "blocked today" : "blocking now")
                    .font(.system(size: 12, weight: .medium))
                    .opacity(0.55)
                    .padding(.top, 10)

                Spacer()
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func clock(_ interval: TimeInterval) -> String {
        let seconds = Int(interval)
        return String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    }
}

private struct PlanCard: View {
    let plan: Plan
    let color: Color

    @ObservedObject var store: PlanStore
    @ObservedObject var model: NotchModel

    @State private var isConfirmingOn = false

    var body: some View {
        Card(color: color) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(plan.name)
                        .font(.system(size: 17, weight: .semibold))
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if plan.isOn {
                        Label("On", systemImage: "lock.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Theme.ink.opacity(0.12)))
                    }
                }

                Text(summary)
                    .font(.system(size: 12, weight: .medium))
                    .opacity(0.6)

                DottedDivider()

                targets

                Spacer(minLength: 0)

                footer
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 14)
        }
        .contentShape(Rectangle())
        .onTapGesture { model.go(.edit(plan.id)) }
    }

    private var summary: String {
        "\(count(plan.domains.count, "site")) · \(count(plan.apps.count, "app"))"
    }

    private var targets: some View {
        let shown = 3
        let rows = plan.domains.map { (Image(systemName: "globe"), $0) } + plan.apps.map { (Image(nsImage: InstalledApps.icon(for: $0)), $0.name) }

        return VStack(alignment: .leading, spacing: 7) {
            ForEach(Array(rows.prefix(shown).enumerated()), id: \.offset) { _, row in
                HStack(spacing: 8) {
                    row.0
                        .resizable()
                        .scaledToFit()
                        .frame(width: 15, height: 15)
                        .opacity(0.8)

                    Text(row.1)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                }
            }

            if rows.count > shown {
                Text("+ \(rows.count - shown) more")
                    .font(.system(size: 12, weight: .medium))
                    .opacity(0.55)
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        if let stopsAt = plan.stopsAt {
            VStack(spacing: 8) {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    DotMatrixText(text: countdown(to: stopsAt, from: context.date), dot: 3.4, gap: 1.7)
                }

                HStack {
                    Text("Turning off")
                        .font(.system(size: 12, weight: .medium))
                        .opacity(0.6)

                    Spacer()

                    Button("Keep it on") {
                        Task { await store.send(.cancelStop(plan.id)) }
                    }
                    .buttonStyle(PillButtonStyle(prominent: false))
                }
            }
            .frame(maxWidth: .infinity)
        } else if plan.isOn {
            HStack {
                Button {
                    model.go(.stop(plan.id))
                } label: {
                    Label("Turn off", systemImage: "lock.open.fill")
                }
                .buttonStyle(PillButtonStyle())

                Spacer()

                Button {
                    model.go(.edit(plan.id))
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(CircleButtonStyle())
                .help("Block more")
            }
        } else if isConfirmingOn {
            VStack(alignment: .leading, spacing: 8) {
                Text("Turning it off later takes 25 typed characters and a 10 minute wait.")
                    .font(.system(size: 12, weight: .medium))
                    .opacity(0.7)
                    .fixedSize(horizontal: false, vertical: true)

                HStack {
                    Button("Turn on") {
                        isConfirmingOn = false
                        Task { await store.send(.turnOn(plan.id)) }
                    }
                    .buttonStyle(PillButtonStyle())

                    Button("Cancel") {
                        isConfirmingOn = false
                    }
                    .buttonStyle(PillButtonStyle(prominent: false))
                }
            }
        } else {
            HStack {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        isConfirmingOn = true
                    }
                } label: {
                    Label("Turn on", systemImage: "play.fill")
                }
                .buttonStyle(PillButtonStyle())

                Spacer()

                Button {
                    model.go(.edit(plan.id))
                } label: {
                    Image(systemName: "pencil")
                }
                .buttonStyle(CircleButtonStyle())
                .help("Edit")
            }
        }
    }

    private func count(_ value: Int, _ noun: String) -> String {
        "\(value) \(noun)\(value == 1 ? "" : "s")"
    }

    private func countdown(to date: Date, from now: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now).rounded(.up)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
