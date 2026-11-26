import NotchCatCore
import SwiftUI

struct PlanEditor: View {
    let plan: Plan

    @ObservedObject var store: PlanStore

    @State private var name = ""
    @State private var newDomain = ""
    @State private var appQuery = ""
    @State private var domainShakes: CGFloat = 0
    @State private var isConfirmingDelete = false

    private var appMatches: [BlockedApp] {
        let blocked = Set(plan.apps.map(\.bundleID))

        return InstalledApps.all
            .filter { !blocked.contains($0.bundleID) && $0.name.localizedCaseInsensitiveContains(appQuery) }
            .prefix(8)
            .map { $0 }
    }

    var body: some View {
        Card(color: Theme.plansCard) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    TextField("", text: $name, prompt: Text("Plan name").foregroundStyle(Theme.ink.opacity(0.4)))
                        .textFieldStyle(.plain)
                        .font(.system(size: 20, weight: .semibold))
                        .disabled(plan.isOn)
                        .onSubmit(saveName)

                    Spacer()

                    if !plan.isOn {
                        Button {
                            if isConfirmingDelete {
                                Task { await store.send(.deletePlan(plan.id)) }
                            } else {
                                setConfirmingDelete(true)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash")

                                if isConfirmingDelete {
                                    Text("Delete")
                                        .transition(.opacity)
                                }
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(isConfirmingDelete ? Color.white : Theme.ink)
                            .padding(.horizontal, 10)
                            .frame(height: 26)
                            .background(Capsule().fill(isConfirmingDelete ? Color(hex: 0xA33A32) : Theme.ink.opacity(0.1)))
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .task(id: isConfirmingDelete) {
                            guard isConfirmingDelete else { return }

                            guard (try? await Task.sleep(for: .seconds(3))) != nil else { return }
                            setConfirmingDelete(false)
                        }
                    }
                }
                .frame(height: 30)

                HStack(alignment: .top, spacing: 16) {
                    websites

                    Rectangle()
                        .fill(Theme.ink.opacity(0.14))
                        .frame(width: 1)

                    apps
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .onAppear { name = plan.name }
        .onDisappear(perform: saveName)
    }

    private var websites: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(title: "Websites", systemImage: "globe", count: plan.domains.count)

            InputField(placeholder: "Add a site, like youtube.com", text: $newDomain, systemImage: "plus")
                .onSubmit(addDomain)
                .modifier(ShakeEffect(animatableData: domainShakes))

            ScrollView(showsIndicators: false) {
                VStack(spacing: 4) {
                    ForEach(plan.domains, id: \.self) { domain in
                        TargetRow(icon: Image(systemName: "globe"), title: domain, actionImage: "xmark", action: plan.isOn ? nil : {
                            var edited = plan
                            edited.domains.removeAll { $0 == domain }
                            save(edited)
                        })
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var apps: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(title: "Apps", systemImage: "square.grid.2x2", count: plan.apps.count)

            InputField(placeholder: "Search apps to block", text: $appQuery, systemImage: "magnifyingglass")

            ScrollView(showsIndicators: false) {
                VStack(spacing: 4) {
                    if appQuery.isEmpty {
                        ForEach(plan.apps, id: \.bundleID) { app in
                            TargetRow(icon: Image(nsImage: InstalledApps.icon(for: app)), title: app.name, actionImage: "xmark", action: plan.isOn ? nil : {
                                var edited = plan
                                edited.apps.removeAll { $0.bundleID == app.bundleID }
                                save(edited)
                            })
                        }
                    } else {
                        ForEach(appMatches, id: \.bundleID) { app in
                            TargetRow(icon: Image(nsImage: InstalledApps.icon(for: app)), title: app.name, actionImage: "plus") {
                                var edited = plan
                                edited.apps.append(app)
                                appQuery = ""
                                save(edited)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func setConfirmingDelete(_ confirming: Bool) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            isConfirmingDelete = confirming
        }
    }

    private func addDomain() {
        guard let domain = Domain.normalize(newDomain) else {
            withAnimation(.linear(duration: 0.4)) { domainShakes += 1 }
            return
        }

        var edited = plan
        edited.domains.insert(domain, at: 0)
        newDomain = ""
        save(edited)
    }

    private func saveName() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !plan.isOn, !trimmed.isEmpty, trimmed != plan.name else { return }

        var edited = plan
        edited.name = trimmed
        save(edited)
    }

    private func save(_ edited: Plan) {
        Task { await store.send(.updatePlan(edited)) }
    }
}

private struct SectionTitle: View {
    let title: String
    let systemImage: String
    let count: Int

    var body: some View {
        HStack(spacing: 6) {
            Label(title, systemImage: systemImage)
                .opacity(0.75)

            Text("\(count)")
                .monospacedDigit()
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(Theme.ink.opacity(0.12)))
        }
        .font(.system(size: 13, weight: .semibold))
    }
}

private struct InputField: View {
    let placeholder: String
    @Binding var text: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .bold))
                .opacity(0.5)

            TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(Theme.ink.opacity(0.4)))
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium))
        }
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.ink.opacity(0.08)))
    }
}

private struct TargetRow: View {
    let icon: Image
    let title: String
    let actionImage: String
    let action: (() -> Void)?

    @State private var lockShakes: CGFloat = 0

    var body: some View {
        HStack(spacing: 8) {
            icon
                .resizable()
                .scaledToFit()
                .frame(width: 16, height: 16)
                .opacity(0.85)

            Text(title)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)

            Spacer(minLength: 4)

            if let action {
                Button(action: action) {
                    Image(systemName: actionImage)
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .opacity(0.55)
            } else {
                Button {
                    withAnimation(.linear(duration: 0.5)) { lockShakes += 1 }
                } label: {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .opacity(0.55)
                .modifier(TiltEffect(animatableData: lockShakes))
            }
        }
        .padding(.horizontal, 9)
        .frame(height: 28)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.ink.opacity(0.05)))
    }
}
