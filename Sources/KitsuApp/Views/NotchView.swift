import KitsuCore
import SwiftUI

struct NotchView: View {
    @ObservedObject var model: NotchModel
    @ObservedObject var store: PlanStore

    let onOpen: () -> Void
    let onClose: () -> Void

    @State private var isHovering = false

    private var bodySize: CGSize {
        if model.isOpen {
            return NotchModel.openSize
        }

        let growth = isHovering ? NotchModel.hoverGrowth : .zero
        return CGSize(width: model.notchSize.width + growth.width, height: model.notchSize.height + growth.height)
    }

    var body: some View {
        ZStack(alignment: .top) {
            NotchShape(earRadius: NotchModel.earRadius, bottomRadius: model.isOpen ? 30 : 10)
                .fill(Color.black)
                .frame(width: bodySize.width + NotchModel.earRadius * 2, height: bodySize.height)
                .onHover { hovering in
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isHovering = hovering && !model.isOpen
                    }
                }
                .onTapGesture {
                    if !model.isOpen {
                        onOpen()
                    }
                }

            if model.isOpen {
                OpenContent(model: model, store: store, onClose: onClose)
                    .frame(width: NotchModel.openSize.width, height: NotchModel.openSize.height)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.96, anchor: .top)).animation(.easeOut(duration: 0.25).delay(0.08)),
                        removal: .opacity.animation(.easeIn(duration: 0.1))
                    ))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onExitCommand(perform: onClose)
    }
}

private struct OpenContent: View {
    @ObservedObject var model: NotchModel
    @ObservedObject var store: PlanStore

    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            header
                .frame(height: model.notchSize.height)

            route
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .overlay(alignment: .bottom) {
            if let error = store.error {
                Text(error)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color(hex: 0x3B2020)))
                    .padding(.bottom, 26)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onTapGesture { store.error = nil }
                    .task(id: error) {
                        try? await Task.sleep(for: .seconds(4))
                        store.error = nil
                    }
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: store.error)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                await store.refresh()
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            if model.route != .plans {
                Button {
                    model.go(.plans)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(ChromeButtonStyle())
            }

            Text("Kitsu")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)

            Spacer(minLength: model.notchSize.width + 24)

            if model.route == .plans {
                Button(action: createPlan) {
                    Label("New plan", systemImage: "plus")
                }
                .buttonStyle(ChromeButtonStyle())
            }

            if !store.anyPlanOn {
                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                }
                .buttonStyle(ChromeButtonStyle())
                .help("Quit Kitsu")
            }

            Button(action: onClose) {
                Image(systemName: "xmark")
            }
            .buttonStyle(ChromeButtonStyle())
        }
    }

    @ViewBuilder
    private var route: some View {
        switch model.route {
        case .plans:
            PlansRow(store: store, model: model)

        case .edit(let id):
            if let plan = store.plan(id) {
                PlanEditor(plan: plan, color: color(of: id), store: store)
            } else {
                Color.clear.onAppear { model.go(.plans) }
            }

        case .stop(let id):
            if let plan = store.plan(id) {
                StopChallenge(plan: plan, color: color(of: id), store: store, model: model)
            } else {
                Color.clear.onAppear { model.go(.plans) }
            }
        }
    }

    private func color(of id: UUID) -> Color {
        Theme.color(at: store.state.plans.firstIndex { $0.id == id } ?? 0)
    }

    private func createPlan() {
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
