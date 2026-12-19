import Foundation
import Testing
@testable import FITgapCore

private let start = Date(timeIntervalSince1970: 1_000_000)
private func records(_ seconds: Range<Int>, _ update: (Int, inout FITActivity.Record) -> Void) -> [FITActivity.Record] {
    seconds.map { second in
        var record = FITActivity.Record(at: start.addingTimeInterval(Double(second)))
        update(second, &record)
        return record
    }
}

@Test func chartSeriesKeepExtremesAndAxes() throws {
    let charts = ActivityCharts(records: records(0..<1001) { second, record in
        record.heartRate = second == 500 ? 190 : 120
        record.distanceMeters = Double(second) * 10
    }, pointLimit: 100)
    let heart = try #require(charts.series[.heartRate])
    #expect(heart.points.count <= 101)
    #expect(heart.maximum == 190)
    #expect(heart.points.map(\.high).max() == 190)
    #expect(abs(heart.average - 120.07) < 0.001)
    #expect(Set(heart.points.map(\.segment)).count == 1)
    #expect(charts.totalMeters == 10_000)
    #expect(charts.totalSeconds == 1000)
    // No recorded speed: it follows from the distance.
    #expect(abs(try #require(charts.series[.speed]).average - 10) < 0.001)
    #expect(charts.series[.cadence] == nil)
    #expect(charts.power == nil)
}

@Test func chartLinesBreakAtPausesAndGaps() throws {
    let ride = records(0..<100) { $1.heartRate = 120 } + records(130..<200) { $1.heartRate = 130 } + records(400..<500) { $1.heartRate = 140 }
    let stop = FITActivity.TimerEvent(date: start.addingTimeInterval(99), running: false)
    let series = try #require(ActivityCharts(records: ride, timerEvents: [stop]).series[.heartRate])
    #expect(Set(series.points.map(\.segment)) == [0, 1, 2])
    // Without the timer event the 30-second gap is bridged, the 200-second one is not.
    let bridged = try #require(ActivityCharts(records: ride).series[.heartRate])
    #expect(Set(bridged.points.map(\.segment)) == [0, 1])
}

@Test func powerAnalysisCountsTimeBestsAndZones() throws {
    // 10 minutes at 100 W, 5 minutes at 250 W.
    let ride = records(0..<900) { $1.power = $0 < 600 ? 100 : 250 }
    let power = try #require(ActivityCharts(records: ride, threshold: 200).power)
    #expect(power.distribution.first { $0.watts == 100 }?.seconds == 600)
    #expect(power.distribution.first { $0.watts == 250 }?.seconds == 300)
    #expect(power.distribution.reduce(0) { $0 + $1.seconds } == 900)
    #expect(power.curve.first { $0.seconds == 300 }?.watts == 250)
    #expect(power.curve.first { $0.seconds == 600 }?.watts == 175)
    #expect(power.curve.last == .init(seconds: 900, watts: 150))
    #expect(power.zones.map(\.seconds) == [600, 0, 0, 0, 0, 300, 0])
    #expect(try #require(power.weighted) > 150)
    #expect(ActivityCharts(records: ride, weighted: 199).power?.weighted == 199)
    #expect(ActivityCharts(records: ride).power?.zones.isEmpty == true)
}

@Test func powerCurveTreatsPausesAsZero() throws {
    let ride = records(0..<60) { $1.power = 200 } + records(660..<720) { $1.power = 200 }
    let power = try #require(ActivityCharts(records: ride).power)
    #expect(power.distribution.reduce(0) { $0 + $1.seconds } == 120)
    #expect(power.curve.first { $0.seconds == 60 }?.watts == 200)
    #expect(power.curve.first { $0.seconds == 120 }?.watts == 100)
}

@Test func emptyAndSingleRecordsGiveNoCharts() {
    #expect(ActivityCharts(records: []).series.isEmpty)
    #expect(ActivityCharts(records: records(0..<1) { $1.power = 100 }).power == nil)
}

@Test func demoFilesFillEveryChart() throws {
    for id in ["recovery", "endurance", "tempo"] {
        let url = try #require(Bundle.module.url(forResource: "FITgap-Demo-\(id)", withExtension: "fit"))
        let charts = ActivityCharts(try FITActivity.read(Data(contentsOf: url)))
        #expect(charts.series[.heartRate] != nil)
        #expect(charts.totalMeters != nil)
        // The demo shows every chart, and none of them as a flat line.
        #expect(Set(charts.series.keys) == Set(ActivityCharts.Channel.allCases))
        for (channel, series) in charts.series {
            let values = series.points.map(\.value)
            #expect(try #require(values.max()) - (try #require(values.min())) > 1, "\(id) \(channel)")
        }
        #expect(try #require(charts.power).distribution.filter { $0.seconds > 0 }.count > 2)
    }
}

@Test func chartsShowOnlyChannelsWithContentForAnySport() {
    // Strength training: heart rate, a speed sensor at zero and a level altitude.
    let strength = ActivityCharts(records: records(0..<600) { second, record in
        record.heartRate = 100 + Double(second % 20)
        record.speed = 0; record.cadence = 0; record.power = 0; record.altitudeMeters = 120
    })
    #expect(Set(strength.series.keys) == [.heartRate])
    #expect(strength.totalMeters == nil)
    // Run without power.
    let run = ActivityCharts(records: records(0..<600) { second, record in
        record.heartRate = 150; record.cadence = 85; record.speed = 3
        record.distanceMeters = Double(second) * 3; record.altitudeMeters = Double(second) / 20
    })
    #expect(Set(run.series.keys) == [.heartRate, .cadence, .speed, .altitude])
    #expect(run.power == nil)
}

@Test func powerOfSparseRecordingsCountsTheWholeTime() throws {
    // One value every 30 seconds still covers the time until the next one.
    let ride = stride(from: 0, through: 1800, by: 30).map { second in
        var record = FITActivity.Record(at: start.addingTimeInterval(Double(second)))
        record.power = 160
        return record
    }
    let power = try #require(ActivityCharts(records: ride).power)
    #expect(power.distribution.reduce(0) { $0 + $1.seconds } == 1801)
    #expect(power.curve.first { $0.seconds == 1200 }?.watts == 160)
}
