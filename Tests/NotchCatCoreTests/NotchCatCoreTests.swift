import Foundation
import Testing
@testable import NotchCatCore

@Test func normalizesDomains() {
    #expect(Domain.normalize("https://www.YouTube.com/shorts?x=1") == "youtube.com")
    #expect(Domain.normalize(" reddit.com:443 ") == "reddit.com")
    #expect(Domain.normalize("m.twitter.com") == "m.twitter.com")
    #expect(Domain.normalize("localhost") == nil)
    #expect(Domain.normalize("bad domain.com") == nil)
}

@Test func otherBrowsersBlockedOnlyWhenAPlanBlocksSites() throws {
    var state = NotchCatState()
    let plan = state.createPlan(name: "Apps")
    try state.turnOn(plan.id)
    #expect(!state.blockedBundleIDs.contains("com.apple.Safari"))

    var withSites = state.plans[0]
    withSites.domains = ["x.com"]
    try state.update(withSites)
    #expect(state.blockedBundleIDs.isSuperset(of: NotchCatState.otherBrowserBundleIDs))
}

@Test func onPlansCanOnlyBeTightened() throws {
    var state = NotchCatState()
    var plan = state.createPlan(name: "Work")
    plan.domains = ["reddit.com", "x.com"]
    try state.update(plan)
    try state.turnOn(plan.id)

    plan.domains = ["reddit.com", "x.com", "youtube.com"]
    try state.update(plan)
    #expect(state.blockedDomains == ["reddit.com", "x.com", "youtube.com"])

    plan.domains = ["reddit.com"]
    #expect(throws: NotchCatError.cannotLoosen) { try state.update(plan) }

    plan.domains = ["reddit.com", "x.com", "youtube.com"]
    plan.name = "Renamed"
    #expect(throws: NotchCatError.cannotLoosen) { try state.update(plan) }

    #expect(throws: NotchCatError.planIsOn) { try state.deletePlan(plan.id) }
}

@Test func editsCannotFlipPlanOn() throws {
    var state = NotchCatState()
    var plan = state.createPlan(name: "Work")
    try state.turnOn(plan.id)

    plan.isOn = false
    try state.update(plan)
    #expect(state.plans[0].isOn)
}

@Test func stoppingNeedsChallengeThenWait() throws {
    var state = NotchCatState()
    let plan = state.createPlan(name: "Work")
    try state.turnOn(plan.id)

    let start = Date()
    #expect(throws: NotchCatError.wrongChallenge) {
        try state.confirmStop(plan.id, typed: "nope", challenge: "abc", now: start)
    }

    try state.confirmStop(plan.id, typed: "abc", challenge: "abc", now: start)
    let finishedEarly = state.finishStops(now: start.addingTimeInterval(599))
    #expect(!finishedEarly)
    #expect(state.plans[0].isOn)

    let finished = state.finishStops(now: start.addingTimeInterval(600))
    #expect(finished)
    #expect(!state.plans[0].isOn)
}

@Test func activityMonitorBlockedOnlyWhilePlanIsOn() throws {
    var state = NotchCatState()
    let plan = state.createPlan(name: "Work")
    #expect(state.blockedBundleIDs.isEmpty)

    try state.turnOn(plan.id)
    #expect(state.blockedBundleIDs == [NotchCatState.activityMonitorBundleID])
    #expect(state.blockedDomains.isEmpty)
}

@Test func defaultsMirrorFocusMePlans() {
    let plans = NotchCatState.defaults.plans

    #expect(plans.map(\.domains.count) == [34, 13])
    #expect(plans[0].apps.count == 3)
    #expect(plans.allSatisfy { !$0.isOn })
    #expect(plans.flatMap(\.domains).allSatisfy { Domain.normalize($0) == $0 })
}

@Test func challengeIsTwentyFiveCharacters() {
    #expect(NotchCatState.makeChallenge().count == 25)
}

@Test func focusTallyCountsOnTimeAndResetsAtMidnight() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!

    let midnight = calendar.startOfDay(for: Date())
    var tally = FocusTally()

    tally.update(anyPlanOn: true, now: midnight.addingTimeInterval(3600), calendar: calendar)
    #expect(tally.total(at: midnight.addingTimeInterval(5400), calendar: calendar) == 1800)

    tally.update(anyPlanOn: false, now: midnight.addingTimeInterval(7200), calendar: calendar)
    #expect(tally.total(at: midnight.addingTimeInterval(9000), calendar: calendar) == 3600)

    tally.update(anyPlanOn: true, now: midnight.addingTimeInterval(86400 - 600), calendar: calendar)
    #expect(tally.total(at: midnight.addingTimeInterval(86400 + 300), calendar: calendar) == 300)

    tally.update(anyPlanOn: false, now: midnight.addingTimeInterval(86400 + 300), calendar: calendar)
    #expect(tally.total(at: midnight.addingTimeInterval(86400 + 900), calendar: calendar) == 300)
}

@Test func focusTallySkipsTimeAsleep() {
    let start = Calendar.current.startOfDay(for: Date()).addingTimeInterval(3600)
    var tally = FocusTally()
    tally.update(anyPlanOn: true, now: start)

    tally.bank(awakeUntil: start.addingTimeInterval(600), resumeAt: start.addingTimeInterval(4200))
    #expect(tally.total(at: start.addingTimeInterval(4500)) == 900)

    tally.bank(awakeUntil: nil, resumeAt: start.addingTimeInterval(9000))
    #expect(tally.total(at: start.addingTimeInterval(9060)) == 660)
}

@Test func readsStateSavedBeforeTheFocusTally() throws {
    let saved = #"{"plans":[{"id":"D87735A5-C84F-4BBB-80F1-E7F870037BA0","name":"Work","domains":["x.com"],"apps":[],"isOn":true}]}"#

    let state = try JSONDecoder().decode(NotchCatState.self, from: Data(saved.utf8))
    #expect(state.plans[0].isOn)
    #expect(state.focus == FocusTally())
}

@Test func breaksStartAfterFocusAndLiftAppBlocks() throws {
    var plan = Plan(name: "Work", domains: ["linkedin.com"], apps: [BlockedApp(bundleID: "com.hnc.Discord", name: "Discord", path: "/Applications/Discord.app")])
    var state = NotchCatState(plans: [plan])
    plan = state.plans[0]
    try state.turnOn(plan.id)

    let start = Calendar.current.startOfDay(for: Date()).addingTimeInterval(3600)
    state.updateFocus(now: start)
    state.advanceBreaks(now: start)
    #expect(state.focusUntilBreak(at: start) == NotchCatState.focusBeforeBreak)

    let due = start.addingTimeInterval(NotchCatState.focusBeforeBreak)
    state.advanceBreaks(now: due)
    #expect(state.breakEndsAt == due.addingTimeInterval(NotchCatState.breakLength))
    #expect(state.blockedBundleIDs == [NotchCatState.activityMonitorBundleID])
    #expect(state.blockedDomains.isEmpty)

    state.advanceBreaks(now: due.addingTimeInterval(NotchCatState.breakLength))
    #expect(state.breakEndsAt == nil)
    #expect(state.blockedBundleIDs.contains("com.hnc.Discord"))
    #expect(state.blockedDomains == ["linkedin.com"])
    #expect(state.focusUntilBreak(at: due.addingTimeInterval(NotchCatState.breakLength)) == NotchCatState.focusBeforeBreak)
}

@Test func plansTurnBackOnEachMorningAtSeven() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!

    let midnight = calendar.startOfDay(for: Date())
    var state = NotchCatState(plans: [Plan(name: "Work"), Plan(name: "Social")])

    state.turnAllOnEachMorning(now: midnight.addingTimeInterval(10 * 3600), calendar: calendar)
    #expect(state.plans.allSatisfy { !$0.isOn })

    let nextDay = midnight.addingTimeInterval(86400)
    state.turnAllOnEachMorning(now: nextDay.addingTimeInterval(6 * 3600), calendar: calendar)
    #expect(state.plans.allSatisfy { !$0.isOn })

    try state.turnOn(state.plans[0].id)
    try state.confirmStop(state.plans[0].id, typed: "a", challenge: "a", now: nextDay)

    state.turnAllOnEachMorning(now: nextDay.addingTimeInterval(7 * 3600 + 60), calendar: calendar)
    #expect(state.plans.allSatisfy { $0.isOn && $0.stopsAt == nil })

    state.plans[1].isOn = false
    state.turnAllOnEachMorning(now: nextDay.addingTimeInterval(20 * 3600), calendar: calendar)
    #expect(!state.plans[1].isOn)
}
