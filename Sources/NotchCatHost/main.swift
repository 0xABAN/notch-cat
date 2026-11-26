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

func send(_ domains: [String]) {
    let message = try! JSONEncoder().encode(["domains": domains])
    var length = UInt32(message.count).littleEndian

    FileHandle.standardOutput.write(Data(bytes: &length, count: 4) + message)
}

var lastSent: [String]?

while true {
    let domains = blockedDomains()

    if domains != lastSent {
        send(domains)
        lastSent = domains
    }

    sleep(1)
}
