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

            TodayCard(focus: store.state.focus, model: model, store: store)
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

    @ObservedObject var model: NotchModel
    @ObservedObject var store: PlanStore

    private static let breakTips = [
        "stand up and stretch.",
        "take a short walk.",
        "step outside for some air.",
        "look out a window, far away.",
        "leave your phone where it is.",
        "refill your water.",
        "breathe slowly for a minute.",
        "roll your shoulders and neck.",
        "rest your eyes on something distant.",
        "do something you enjoy, off-screen.",
    ]

    private static let quotes = [
        "do it anyway.",
        "start before you’re ready.",
        "one thing at a time.",
        "done beats perfect.",
        "discipline is freedom.",
        "keep going.",
        "make it count.",
        "show up today.",
        "small steps, every day.",
        "focus is a choice.",
        "future you says thanks.",
        "stay with it.",
        "deep work wins.",
        "progress, not perfection.",
        "begin anywhere.",
        "just start.",
        "less noise, more work.",
        "earn your rest.",
        "do the hard part first.",
        "attention is everything.",
        "be here now.",
        "make it happen.",
        "consistency compounds.",
        "momentum is built.",
        "you’ve got this.",
        "one more page.",
        "slow is smooth.",
        "smooth is fast.",
        "finish what you start.",
        "guard your time.",
        "trust the process.",
        "the work is the way.",
        "do less, better.",
        "nothing worth it is easy.",
        "eyes on the work.",
        "today, not someday.",
        "action cures fear.",
        "don’t break the chain.",
        "build, don’t scroll.",
        "comfort is the enemy.",
        "stay hungry.",
        "the scroll can wait.",
        "make today matter.",
        "effort over ease.",
        "dream big, work small.",
        "hard now, easy later.",
        "keep your promise.",
        "own the hour.",
        "clarity comes from action.",
        "one task, full focus.",
        "minutes make hours.",
        "you chose this.",
        "fall in love with the work.",
        "show up, then improve.",
        "keep it simple.",
        "the clock is ticking.",
        "do the next right thing.",
        "quiet mind, loud work.",
        "grit beats talent.",
        "make the time.",
        "be patient, be relentless.",
        "no zero days.",
        "habits shape futures.",
        "work now, wander later.",
    ]

    @State private var quoteIndex = Int.random(in: 0..<quotes.count)

    var body: some View {
        Card(color: Theme.todayCard) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Today")
                        .font(.system(size: 17, weight: .semibold))

                    Spacer()

                    if model.breakEndsAt != nil {
                        Button {
                            Task { await store.send(.endBreak) }
                        } label: {
                            Label("End break", systemImage: "cup.and.saucer")
                        }
                        .buttonStyle(CompactButtonStyle())
                    }
                }

                Spacer()

                VStack(spacing: 10) {
                    TimelineView(.periodic(from: lastMinuteMark, by: isRunning ? 1 : 60)) { context in
                        DotMatrixText(
                            text: clock(focus.total(at: context.date)),
                            dimsColon: isRunning && Int(context.date.timeIntervalSince(lastMinuteMark).rounded()) % 2 == 1
                        )
                    }

                    Text(line)
                        .font(.system(size: 12, weight: .medium))
                        .multilineTextAlignment(.center)
                        .opacity(0.55)
                        .id(line)
                        .transition(.opacity)

                    if model.breakEndsAt == nil, let minutes = model.minutesUntilBreak {
                        Label("\(minutes)m", systemImage: "cup.and.saucer.fill")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .labelStyle(.titleAndIcon)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Theme.ink.opacity(0.1)))
                            .opacity(0.75)
                            .padding(.top, 2)
                    }
                }
                .frame(maxWidth: .infinity)

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .task {
            while (try? await Task.sleep(for: .seconds(20))) != nil {
                withAnimation(.easeInOut(duration: 0.4)) {
                    quoteIndex = (quoteIndex + 1) % Self.quotes.count
                }
            }
        }
    }

    private var line: String {
        guard let breakEndsAt = model.breakEndsAt else { return "“\(Self.quotes[quoteIndex])”" }

        return Self.breakTips[Int(breakEndsAt.timeIntervalSinceReferenceDate) % Self.breakTips.count]
    }

    private var isRunning: Bool {
        focus.runningSince != nil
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
