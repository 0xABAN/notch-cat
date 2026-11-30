import NotchCatCore
import SwiftUI

struct NotchView: View {
    @ObservedObject var model: NotchModel
    @ObservedObject var store: PlanStore

    let onOpen: () -> Void
    let onClose: () -> Void

    private var showsPill: Bool {
        !model.isOpen && model.showsBreakPill
    }

    private var bodySize: CGSize {
        if model.isOpen {
            return NotchModel.openSize
        }

        return CGSize(width: model.notchSize.width + (showsPill ? NotchModel.breakWing : 0), height: model.notchSize.height)
    }

    var body: some View {
        let shape = NotchShape(bottomRadius: model.isOpen ? 30 : 10)

        ZStack(alignment: .top) {
            shape
                .fill(Color.black)
                .onTapGesture {
                    if !model.isOpen {
                        onOpen()
                    }
                }

            if !model.isOpen, let target = model.breakEndsAt ?? model.breakStartsAt {
                BreakPill(
                    endsAt: target,
                    notchSize: model.notchSize,
                    color: model.breakEndsAt == nil ? BreakPill.warningColor : BreakPill.breakColor
                )
                .transition(.opacity)
            }

            if model.isOpen {
                OpenContent(model: model, store: store, onClose: onClose)
                    .frame(width: NotchModel.openSize.width, height: NotchModel.openSize.height)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.96, anchor: .top)).animation(.easeOut(duration: 0.25).delay(0.08)),
                        removal: .opacity.combined(with: .scale(scale: 0.96, anchor: .top)).animation(.easeIn(duration: 0.18))
                    ))
            }
        }
        .frame(width: bodySize.width + NotchModel.earRadius * 2, height: bodySize.height, alignment: .top)
        .clipShape(shape)
        .offset(x: showsPill ? NotchModel.breakWing / 2 : 0)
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

            Mascot()

            Spacer(minLength: model.notchSize.width + 24)

            if !store.anyPlanOn {
                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                }
                .buttonStyle(ChromeButtonStyle())
                .help("Quit Notch Cat")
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
            HomeView(store: store, model: model)

        case .edit(let id):
            if let plan = store.plan(id) {
                PlanEditor(plan: plan, store: store)
            } else {
                Color.clear.onAppear { model.go(.plans) }
            }

        case .stop(let id):
            if let plan = store.plan(id) {
                StopChallenge(plan: plan, store: store, model: model)
            } else {
                Color.clear.onAppear { model.go(.plans) }
            }
        }
    }
}
