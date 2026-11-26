import NotchCatCore
import SwiftUI

struct HomeView: View {
    @ObservedObject var store: PlanStore
    @ObservedObject var model: NotchModel

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            PlansCard(store: store, model: model)

            NotepadCard()
                .frame(width: 236)

            TodayCard(focus: store.state.focus)
                .frame(width: 196)
        }
    }
}

private struct PlansCard: View {
    @ObservedObject var store: PlanStore
    @ObservedObject var model: NotchModel

    var body: some View {
        Card(color: Theme.plansCard) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Plans")
                        .font(.system(size: 17, weight: .semibold))

                    Spacer()

                    Button(action: createPlan) {
                        Label("New plan", systemImage: "plus")
                    }
                    .buttonStyle(CompactButtonStyle())
                    .disabled(!store.isReachable)
                }

                if !store.isReachable || store.state.plans.isEmpty {
                    Spacer()

                    Text(store.isReachable ? "No plans yet. Add one with New plan." : "Can't reach Notch Cat's background service.")
                        .font(.system(size: 13, weight: .medium))
                        .opacity(0.6)
                        .frame(maxWidth: .infinity)

                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            ForEach(store.state.plans) { plan in
                                PlanRow(plan: plan, store: store, model: model)

                                if plan.id != store.state.plans.last?.id {
                                    DottedDivider()
                                        .padding(.horizontal, 8)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, -8)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
    }
}

private extension PlansCard {
    func createPlan() {
        Task {
            let existing = Set(store.state.plans.map(\.id))

            guard
                let response = await store.send(.createPlan(name: "New plan")),
                let created = response.state.plans.first(where: { !existing.contains($0.id) })
            else { return }

            model.go(.edit(created.id))
        }
    }
}

private struct PlanRow: View {
    let plan: Plan

    @ObservedObject var store: PlanStore
    @ObservedObject var model: NotchModel

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: plan.isOn ? "lock.circle.fill" : "circle")
                .font(.system(size: 17))
                .opacity(plan.isOn ? 0.85 : 0.45)

            VStack(alignment: .leading, spacing: 2) {
                Text(plan.name)
                    .font(.system(size: 14, weight: .medium))
                    .lineLimit(1)

                if let stopsAt = plan.stopsAt {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text("Turning off in \(countdown(to: stopsAt, from: context.date))")
                    }
                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                    .lineLimit(1)
                    .opacity(0.6)
                }
            }

            Spacer(minLength: 8)

            controls
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 8)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.ink.opacity(isHovered ? 0.07 : 0)))
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) { isHovered = hovering }
        }
        .onTapGesture { model.go(.edit(plan.id)) }
    }

    @ViewBuilder
    private var controls: some View {
        if plan.stopsAt != nil {
            Button("Keep on") {
                Task { await store.send(.cancelStop(plan.id)) }
            }
            .buttonStyle(CompactButtonStyle())
        } else if plan.isOn {
            Button {
                model.go(.stop(plan.id))
            } label: {
                Image(systemName: "lock.open.fill")
            }
            .buttonStyle(CircleButtonStyle())
        } else {
            Button {
                Task { await store.send(.turnOn(plan.id)) }
            } label: {
                Image(systemName: "play.fill")
            }
            .buttonStyle(CircleButtonStyle())
        }
    }

    private func countdown(to date: Date, from now: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now).rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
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

                TimelineView(.periodic(from: lastMinuteMark, by: 60)) { context in
                    DotMatrixText(text: clock(focus.total(at: context.date)))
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

    private var lastMinuteMark: Date {
        let now = Date()
        return now.addingTimeInterval(-focus.total(at: now).truncatingRemainder(dividingBy: 60))
    }

    private func clock(_ interval: TimeInterval) -> String {
        let minutes = Int(interval) / 60
        return String(format: "%d:%02d", minutes / 60, minutes % 60)
    }
}
