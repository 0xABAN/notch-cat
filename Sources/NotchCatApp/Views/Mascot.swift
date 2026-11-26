import SwiftUI

struct Mascot: View {
    private let size: CGFloat = 26

    @State private var isTilted = false

    private static let image = Bundle.main.image(forResource: "mascot")!

    var body: some View {
        Image(nsImage: Self.image)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .rotationEffect(.degrees(isTilted ? 6 : -6), anchor: .bottom)
            .accessibilityLabel("Notch Cat")
            .onAppear {
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                    isTilted = true
                }
            }
    }
}
