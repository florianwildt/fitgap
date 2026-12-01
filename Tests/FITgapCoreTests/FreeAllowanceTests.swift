import Foundation
import Testing
@testable import FITgapCore

private func ride(_ id: Int, daysAgo: Double) -> ActivityRecord {
    ActivityRecord(source: .mywhoosh, remoteID: "\(id)", name: "Ride \(id)", date: Date(timeIntervalSinceNow: -daysAgo * 86_400),
                   duration: 3600, status: .pending)
}

@Test func freeAllowanceLoadsTheNewestUpToTheLimit() {
    let rides = (0..<15).map { ride($0, daysAgo: Double($0)) }.shuffled()
    let allowed = FreeAllowance().admissible(rides)
    #expect(allowed == Set((0..<FreeAllowance.limit).map { ride($0, daysAgo: 0).key }))
}

@Test func usedSlotsStayTakenAndReloadingCostsNothing() {
    var allowance = FreeAllowance()
    let rides = (0..<12).map { ride($0, daysAgo: Double($0)) }
    for record in rides { allowance.use(record.key) }
    #expect(allowance.used == FreeAllowance.limit && allowance.remaining == 0)
    #expect(allowance.allows(rides[0].key))
    #expect(!allowance.allows(rides[11].key))
    // A counted activity whose file was deleted may load again; new ones may not.
    #expect(allowance.admissible([rides[3], rides[11]]) == [rides[3].key])
}

@Test func freeAllowanceSurvivesInTheKeychain() {
    let store = FreeAllowanceStore(service: "org.fitgap.allowance.test.\(UUID().uuidString)")
    defer { store.remove() }
    #expect(store.read() == FreeAllowance())
    var allowance = FreeAllowance()
    allowance.use(ride(1, daysAgo: 1).key)
    store.write(allowance)
    allowance.use(ride(2, daysAgo: 2).key)
    store.write(allowance)
    #expect(store.read() == allowance)
}
