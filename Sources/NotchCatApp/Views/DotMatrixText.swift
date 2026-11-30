import SwiftUI

struct DotMatrixText: View {
    let text: String
    var dimsColon = false
    var dot: CGFloat = 3.8
    var color = Color.black

    private var gap: CGFloat { dot * 0.58 }
    private let spacing = 1

    private static let glyphs: [Character: [String]] = [
        "0": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
        "3": ["11111", "00010", "00100", "00010", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
        ":": ["0", "0", "1", "0", "1", "0", "0"],
    ]

    private var pitch: CGFloat { dot + gap }

    private var columns: Int {
        text.reduce(0) { $0 + (Self.glyphs[$1]?[0].count ?? 0) + spacing } - spacing
    }

    private func opacity(of character: Character) -> Double {
        switch character {
        case "0": 0.7
        case ":": dimsColon ? 0.15 : 1
        default: 1
        }
    }

    var body: some View {
        Canvas { context, _ in
            var x: CGFloat = 0

            for character in text {
                guard let rows = Self.glyphs[character] else { continue }

                let ink: GraphicsContext.Shading = .color(color.opacity(opacity(of: character)))

                for (row, bits) in rows.enumerated() {
                    for (column, bit) in bits.enumerated() where bit == "1" {
                        let rect = CGRect(x: x + CGFloat(column) * pitch, y: CGFloat(row) * pitch, width: dot, height: dot)
                        context.fill(Path(ellipseIn: rect), with: ink)
                    }
                }

                x += CGFloat(rows[0].count + spacing) * pitch
            }
        }
        .frame(width: CGFloat(columns) * pitch, height: 7 * pitch)
    }
}
