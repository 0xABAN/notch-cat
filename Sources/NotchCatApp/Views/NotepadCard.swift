import SwiftUI

struct NotepadCard: View {
    @State private var day = Date()
    @State private var text = ""

    private var wordCount: Int {
        text.split(whereSeparator: \.isWhitespace).count
    }

    var body: some View {
        Card(color: Theme.notesCard) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Notepad", systemImage: "square.and.pencil")
                    .font(.system(size: 17, weight: .semibold))

                Text(day.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "en_GB"))))
                    .font(.system(size: 12, weight: .medium))
                    .opacity(0.6)

                Rectangle()
                    .fill(Theme.ink.opacity(0.15))
                    .frame(height: 1)

                TextEditor(text: $text)
                    .font(.system(size: 14))
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .tint(Theme.ink)
                    .padding(.horizontal, -5)
                    .onChange(of: text) { DailyNote.save(text, for: day) }

                Label("\(wordCount) \(wordCount == 1 ? "word" : "words")", systemImage: "text.alignleft")
                    .font(.system(size: 12, weight: .medium))
                    .opacity(0.55)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .onAppear {
            day = Date()
            text = DailyNote.load(for: day)
        }
    }
}

private enum DailyNote {
    static let folder = URL.applicationSupportDirectory.appending(path: "Notch Cat/Notes")

    static func url(for day: Date) -> URL {
        folder.appending(path: day.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day()) + ".txt")
    }

    static func load(for day: Date) -> String {
        (try? String(contentsOf: url(for: day), encoding: .utf8)) ?? ""
    }

    static func save(_ text: String, for day: Date) {
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try! text.write(to: url(for: day), atomically: true, encoding: .utf8)
    }
}
