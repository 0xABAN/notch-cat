import KitsuCore
import SwiftUI

struct StopChallenge: View {
    let plan: Plan
    let color: Color

    @ObservedObject var store: PlanStore
    @ObservedObject var model: NotchModel

    @State private var challenge = ""
    @State private var typed = ""
    @State private var shakes: CGFloat = 0
    @FocusState private var isFocused: Bool

    var body: some View {
        Card(color: color) {
            VStack(spacing: 16) {
                VStack(spacing: 5) {
                    Text("Turn off \(plan.name)?")
                        .font(.system(size: 20, weight: .semibold))

                    Text("Type these characters exactly. One mistake and you get new ones.\nThen Kitsu keeps blocking for 10 more minutes.")
                        .font(.system(size: 12, weight: .medium))
                        .multilineTextAlignment(.center)
                        .opacity(0.65)
                }

                Text(styledChallenge)
                    .font(.system(size: 22, weight: .medium, design: .monospaced))
                    .modifier(ShakeEffect(animatableData: shakes))

                TextField("", text: $typed, prompt: Text("Start typing…").foregroundStyle(Theme.ink.opacity(0.4)))
                    .textFieldStyle(.plain)
                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .frame(width: 380, height: 36)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.ink.opacity(0.08)))
                    .focused($isFocused)
                    .onChange(of: typed) { old, new in check(old: old, new: new) }

                Button("Never mind") {
                    model.go(.plans)
                }
                .buttonStyle(PillButtonStyle(prominent: false))
            }
            .padding(.top, 6)
            .frame(maxWidth: .infinity)
        }
        .task {
            await newChallenge()
            isFocused = true
        }
    }

    private var styledChallenge: AttributedString {
        var result = AttributedString()

        for (index, character) in challenge.enumerated() {
            var piece = AttributedString(String(character))
            piece.foregroundColor = index < typed.count ? Theme.ink.opacity(0.28) : Theme.ink
            result += piece

            if index % 5 == 4 && index < challenge.count - 1 {
                result += AttributedString(" ")
            }
        }

        return result
    }

    private func check(old: String, new: String) {
        guard !challenge.isEmpty else { return }

        let pasted = new.count > old.count + 1
        guard !pasted, challenge.hasPrefix(new) else {
            fail()
            return
        }

        if new == challenge {
            Task {
                let response = await store.send(.confirmStop(plan.id, typed: new))
                response?.error == nil ? model.go(.plans) : fail()
            }
        }
    }

    private func fail() {
        withAnimation(.linear(duration: 0.4)) { shakes += 1 }
        typed = ""
        challenge = ""

        Task { await newChallenge() }
    }

    private func newChallenge() async {
        challenge = await store.send(.requestChallenge(plan.id))?.challenge ?? ""
    }
}
