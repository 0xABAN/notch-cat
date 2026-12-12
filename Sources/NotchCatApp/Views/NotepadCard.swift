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
                    .onChange(of: text) { Note.save(text) }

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
            text = Note.load()
        }
    }
}

private enum Note {
    static let folder = URL.applicationSupportDirectory.appending(path: "Notch Cat/Notes")
    static let url = folder.appending(path: "notes.txt")

    static func load() -> String {
        if let text = try? String(contentsOf: url, encoding: .utf8) {
            return text
        }

        return latestDailyNote()
    }

    static func save(_ text: String) {
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try! text.write(to: url, atomically: true, encoding: .utf8)
    }

    private static func latestDailyNote() -> String {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path())) ?? []

        let notes = names
            .filter { $0.hasPrefix("20") && $0.hasSuffix(".txt") }
            .sorted(by: >)
            .compactMap { try? String(contentsOf: folder.appending(path: $0), encoding: .utf8) }

        return notes.first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? ""
    }
}
