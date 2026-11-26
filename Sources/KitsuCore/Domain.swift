import Foundation

public enum Domain {
    public static func normalize(_ input: String) -> String? {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        if let scheme = text.range(of: "://") {
            text = String(text[scheme.upperBound...])
        }

        if let end = text.firstIndex(where: { "/?#:".contains($0) }) {
            text = String(text[..<end])
        }

        if text.hasPrefix("www.") {
            text.removeFirst(4)
        }

        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789.-")
        let isValid = text.contains(".")
            && !text.hasPrefix(".")
            && !text.hasSuffix(".")
            && text.unicodeScalars.allSatisfy { allowed.contains($0) }

        return isValid ? text : nil
    }

    public static func hostnames(for domain: String) -> [String] {
        [domain, "www.\(domain)", "m.\(domain)"]
    }
}
