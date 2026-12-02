import Foundation
import Testing
@testable import FITgapCore

private func prompt() -> ReviewPrompt {
    let suite = "org.fitgap.review.test.\(UUID().uuidString)"
    return ReviewPrompt(defaults: UserDefaults(suiteName: suite)!)
}

@Test func reviewWaitsForThreeSavedWorkouts() {
    let review = prompt()
    #expect(!review.record(saved: 0, version: "0.4.2"))
    #expect(!review.record(saved: 2, version: "0.4.2"))
    #expect(review.record(saved: 1, version: "0.4.2"))
    #expect(review.saved == 3)
}

@Test func reviewAsksOncePerVersion() {
    let review = prompt()
    #expect(review.record(saved: 5, version: "0.4.2"))
    review.requested(version: "0.4.2")
    #expect(!review.record(saved: 1, version: "0.4.2"))
    #expect(review.record(saved: 1, version: "0.4.3"))
}
