import Foundation
import Testing
@testable import FITgapCore

@Test func bundledDemoUsesIndependentLibraryWithConsistentMetricsAndVerifiedExports() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let real = root.appendingPathComponent("Real")
    let demo = DemoLibrary(realDirectory: real)
    let records = try demo.load()
    #expect(records.count == 3)
    #expect(!FileManager.default.fileExists(atPath: real.path))
    // Values written by the official Garmin FIT SDK in scripts/generate-demo-fit.py; tempo is a real virtual ride with a pause.
    let samples: [(meters: Double, ascent: Double, timer: Double, elapsed: Double, heart: Double, maximumHeart: Double, power: Double)] = [
        (10800, 30, 1800, 1800, 121, 130, 138), (28800, 120, 3600, 3600, 147, 162, 195), (15202.68, 112, 2064, 2223, 143, 171, 156)]
    for (record, expected) in zip(records, samples) {
        #expect(record.source == .demo)
        // The whole timeline is counted for picking the fullest copy among duplicates.
        #expect((record.metrics?.richness?.samples ?? 0) > 0)
        let metrics = try #require(record.metrics)
        #expect(abs(try #require(metrics.distanceMeters) - expected.meters) < 0.02)
        #expect(metrics.ascentMeters == expected.ascent)
        #expect(metrics.timerSeconds == expected.timer && metrics.elapsedSeconds == expected.elapsed)
        #expect(metrics.averageHeartRate == expected.heart && metrics.maximumHeartRate == expected.maximumHeart)
        #expect(metrics.averagePowerWatts == expected.power)
        #expect(metrics.sport == 2 && metrics.subSport == 58)
        let original = try demo.library.verifiedFile(for: record)
        let exported = try demo.export(record)
        #expect(exported.lastPathComponent.hasPrefix("FITgap-Demo-"))
        #expect(try Data(contentsOf: original) == Data(contentsOf: exported))
        #expect(record.receipt!.byteCount < 100_000)
    }
    // A demo cache from before the extended session fields is read again once.
    var legacy = records
    legacy[1].metrics = try JSONDecoder().decode(ActivityMetrics.self, from: Data(#"{"distanceMeters":28800}"#.utf8))
    #expect(legacy[1].needsMetrics)
    try demo.library.save(legacy)
    #expect(try demo.load()[1].metrics == records[1].metrics)
    // A copy from an older app version is replaced by the bundled file, e.g. once the demos gained a route.
    var stale = try demo.load()
    stale[0] = try demo.library.deletingFile(for: stale[0])
    stale[0].status = .available
    stale[0].receipt = try demo.library.files.save(Data(contentsOf: demo.library.verifiedFile(for: stale[2])), key: stale[0].key)
    stale[0].duration = 2400
    try demo.library.save(stale)
    #expect(try demo.load()[0].receipt?.sha256 == records[0].receipt?.sha256)
    #expect(try demo.load()[0].duration == records[0].duration)
    #expect(try demo.library.activity(for: records[0]).route().count == 361)
    // The list preview is stored beside the original and dropped with it.
    let preview = try demo.library.routePreview(for: records[0])
    #expect(preview.count == 361)
    #expect(try demo.library.routePreview(for: records[0]) == preview)
    let sidecar = demo.library.files.directory.appendingPathComponent(records[0].key.filename + ".route")
    #expect(FileManager.default.fileExists(atPath: sidecar.path))
    _ = try demo.library.deletingFile(for: records[0])
    #expect(!FileManager.default.fileExists(atPath: sidecar.path))
    _ = try demo.load()
    let record = records[0]
    let file = try demo.library.verifiedFile(for: record)
    try Data("deliberately corrupt synthetic file".utf8).write(to: file)
    #expect(throws: LibraryError.self) { try demo.export(record) }
    #expect(throws: LibraryError.self) {
        try demo.restoring(ActivityRecord(source: .wahoo, remoteID: "recovery", name: "", date: nil, duration: nil))
    }
    #expect(throws: LibraryError.self) {
        try demo.export(ActivityRecord(source: .demo, remoteID: "../unknown", name: "", date: nil, duration: nil))
    }
}
