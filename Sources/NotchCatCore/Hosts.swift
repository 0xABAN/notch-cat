import Foundation

public enum Hosts {
    static let begin = "# notchcat:begin"
    static let end = "# notchcat:end"

    public static func apply(domains: [String], to contents: String) -> String {
        var lines = contents.components(separatedBy: "\n")

        if let start = lines.firstIndex(of: begin), let stop = lines.firstIndex(of: end), start < stop {
            lines.removeSubrange(start...stop)
        }

        while lines.last == "" {
            lines.removeLast()
        }

        if !domains.isEmpty {
            let hostnames = domains.sorted().flatMap(Domain.hostnames)

            lines.append(begin)
            lines += hostnames.map { "0.0.0.0 \($0)" }
            lines += hostnames.map { ":: \($0)" }
            lines.append(end)
        }

        return lines.joined(separator: "\n") + "\n"
    }
}
