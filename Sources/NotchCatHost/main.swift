import Foundation
import NotchCatCore

Thread.detachNewThread {
    while !FileHandle.standardInput.availableData.isEmpty {}
    exit(0)
}

func blockedDomains() -> [String] {
    guard let data = try? Data(contentsOf: NotchCatPaths.stateURL) else { return [] }

    return try! JSONDecoder().decode(NotchCatState.self, from: data).blockedDomains
}

struct Message: Encodable, Equatable {
    let domains: [String]
    let nextBreakAt: Double?
}

func nextBreakAt() -> Double? {
    guard let data = try? Data(contentsOf: NotchCatPaths.breakURL) else { return nil }

    return try! JSONDecoder().decode(BreakSchedule.self, from: data).nextBreakAt.map { $0.timeIntervalSince1970 * 1000 }
}

func send(_ message: Message) {
    let message = try! JSONEncoder().encode(message)
    var length = UInt32(message.count).littleEndian

    FileHandle.standardOutput.write(Data(bytes: &length, count: 4) + message)
}

var lastSent: Message?

while true {
    let message = Message(domains: blockedDomains(), nextBreakAt: nextBreakAt())

    if message != lastSent {
        send(message)
        lastSent = message
    }

    sleep(1)
}
