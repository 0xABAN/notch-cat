import SwiftUI

enum Theme {
    static let plansCard = Color(hex: 0x8BA894)
    static let notesCard = Color(hex: 0xA39D63)
    static let todayCard = Color(hex: 0x9D96B4)
    static let ink = Color(hex: 0x14181A)
    static let chrome = Color(hex: 0x191919)
    static let chromeSelected = Color(hex: 0x2C2C2E)

    static let grain: Image = {
        let side = 160
        var pixels = [UInt8](repeating: 255, count: side * side * 4)

        for offset in stride(from: 0, to: pixels.count, by: 4) {
            let value = UInt8.random(in: 0...255)
            pixels[offset] = value
            pixels[offset + 1] = value
            pixels[offset + 2] = value
        }

        let image = CGImage(
            width: side,
            height: side,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: CGDataProvider(data: Data(pixels) as CFData)!,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )!

        return Image(decorative: image, scale: 2).resizable(resizingMode: .tile)
    }()
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

struct Card<Content: View>: View {
    let color: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Theme.ink.opacity(0.16))
                .frame(width: 30, height: 4)
                .padding(.top, 7)

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .foregroundStyle(Theme.ink)
        .background {
            color.overlay(Theme.grain.blendMode(.overlay).opacity(0.14))
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct DottedDivider: View {
    var body: some View {
        Line()
            .stroke(Theme.ink.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
            .frame(height: 1)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            }
        }
    }
}

struct HoverReader<Content: View>: View {
    @ViewBuilder let content: (Bool) -> Content

    @State private var isHovered = false

    var body: some View {
        content(isHovered)
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.15)) { isHovered = hovering }
            }
    }
}

struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HoverReader { isHovered in
            configuration.label
                .font(.system(size: 14, weight: .semibold))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 16)
                .frame(height: 36)
                .background(Capsule().fill(Theme.ink.opacity(configuration.isPressed ? 0.2 : isHovered ? 0.15 : 0.09)))
                .contentShape(Capsule())
        }
    }
}

struct CompactButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HoverReader { isHovered in
            configuration.label
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Capsule().fill(Theme.ink.opacity(configuration.isPressed ? 0.22 : isHovered ? 0.17 : 0.1)))
                .contentShape(Capsule())
        }
    }
}

struct CircleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HoverReader { isHovered in
            configuration.label
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.black.opacity(configuration.isPressed ? 0.55 : isHovered ? 0.45 : 0.3)))
                .scaleEffect(isHovered ? 1.08 : 1)
                .contentShape(Circle())
        }
    }
}

struct ChromeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HoverReader { isHovered in
            configuration.label
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(configuration.isPressed ? 0.6 : isHovered ? 1 : 0.85))
                .padding(.horizontal, 11)
                .frame(height: 26)
                .background(Capsule().fill(configuration.isPressed || isHovered ? Theme.chromeSelected : Theme.chrome))
                .contentShape(Capsule())
        }
    }
}

struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HoverReader { isHovered in
            configuration.label
                .font(.system(size: 10, weight: .bold))
                .frame(width: 20, height: 20)
                .background(Circle().fill(Theme.ink.opacity(isHovered ? 0.1 : 0)))
                .opacity(configuration.isPressed ? 1 : isHovered ? 0.85 : 0.55)
                .contentShape(Circle())
        }
    }
}

struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 8 * sin(animatableData * .pi * 4), y: 0))
    }
}

struct TiltEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let progress = animatableData - animatableData.rounded(.down)
        let angle = 0.3 * sin(progress * .pi * 4) * (1 - progress)

        let tilt = CGAffineTransform(translationX: size.width / 2, y: size.height / 2)
            .rotated(by: angle)
            .translatedBy(x: -size.width / 2, y: -size.height / 2)

        return ProjectionTransform(tilt)
    }
}
