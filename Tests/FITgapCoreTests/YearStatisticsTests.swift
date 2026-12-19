import Foundation
import Testing
@testable import FITgapCore

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 10) -> Date {
    utc.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

private func entry(_ id: String, _ start: Date, minutes: Double, km: Double?, category: StatsCategory = .cycling,
                   health: Bool = false, ascent: Double? = nil) -> StatsEntry {
    StatsEntry(origin: health ? .health(UUID(), id) : .fitgap(ActivityKey(source: "wahoo", id: id)),
               interval: DateInterval(start: start, duration: minutes * 60), category: category,
               distanceMeters: km.map { $0 * 1000 }, ascentMeters: ascent)
}

@Test func healthWorkoutsCoveredByFITgapCountOnce() {
    let ride = entry("ride", day(2026, 5, 1), minutes: 60, km: 30)
    let watchCopy = entry("watch", day(2026, 5, 1).addingTimeInterval(120), minutes: 55, km: 29, health: true)
    let walk = entry("walk", day(2026, 5, 1, hour: 18), minutes: 30, km: 2, category: .walking, health: true)
    let merged = StatsMerge.merge(fitgap: [ride], health: [walk, watchCopy])
    #expect(merged.map(\.origin) == [ride.origin, walk.origin])
}

@Test func summaryTotalsSeriesAndRecords() {
    let entries = [
        entry("a", day(2026, 1, 3), minutes: 60, km: 30, ascent: 300),
        entry("b", day(2026, 1, 4), minutes: 120, km: 70),
        entry("c", day(2026, 3, 1), minutes: 45, km: 10, category: .running),
        entry("d", day(2025, 12, 31), minutes: 30, km: 15)
    ]
    let year = YearSummary(year: 2026, entries: entries, calendar: utc)
    #expect(year.count == 3 && year.total(.distance) == 110_000 && year.activeDays == 3)
    #expect(year.monthly(.distance)[0] == 100_000 && year.monthly(.distance)[2] == 10_000)
    #expect(year.cumulative(.distance).last?.value == 110_000)
    #expect(year.best(.distance)?.origin == entries[1].origin)
    #expect(year.longestStreak == 2 && year.missing(.ascent) == 2)
    #expect(YearSummary(year: 2026, entries: entries, categories: [.running], calendar: utc).count == 1)
    #expect(YearSummary.change(110, from: 100)! > 0.099 && YearSummary.change(1, from: 0) == nil)
}

@Test func yearToDateComparesUpToTheSameDate() {
    let entries = [entry("early", day(2025, 2, 1), minutes: 60, km: 20), entry("late", day(2025, 9, 1), minutes: 60, km: 40)]
    let cutoff = YearSummary.sameDate(day(2026, 6, 15), inYear: 2025, calendar: utc)
    #expect(YearSummary(year: 2025, entries: entries, until: cutoff, calendar: utc).total(.distance) == 20_000)
    #expect(utc.component(.month, from: YearSummary.sameDate(day(2028, 2, 29), inYear: 2027, calendar: utc)) == 3)
}

@Test func photosArePlacedAlongTheTrackByTime() {
    let start = day(2026, 5, 1)
    let track = [TrackPlacement.Point(date: start, latitude: 50, longitude: 8),
                 TrackPlacement.Point(date: start.addingTimeInterval(100), latitude: 51, longitude: 9)]
    let middle = TrackPlacement.position(at: start.addingTimeInterval(25), in: track)
    #expect(middle?.latitude == 50.25 && middle?.longitude == 8.25)
    #expect(TrackPlacement.position(at: start.addingTimeInterval(-60), in: track)?.latitude == 50)
    #expect(TrackPlacement.position(at: start.addingTimeInterval(3600), in: track) == nil)
    let groups = TrackPlacement.groups([(50.0, 8.0), (50.0001, 8.0), (51.0, 9.0)], meters: 100) { ($0.0, $0.1) }
    #expect(groups.map(\.count) == [2, 1])
}

@Test func forecastProjectsThePaceToTheYearEnd() throws {
    let range = YearSummary.range(2026, calendar: utc)
    let half = range.start.addingTimeInterval(range.duration / 2)
    let forecast = try #require(StatsForecast.make(total: 1_000_000, now: half, year: 2026, target: 1_500_000, calendar: utc))
    #expect(abs(forecast.yearEnd - 2_000_000) < 1)
    // At this pace 1,500 km are reached three quarters into the year.
    #expect(abs(forecast.reached!.timeIntervalSince(range.start) - range.duration * 0.75) < 1)
    #expect(forecast.perWeek! > 0)
    let short = try #require(StatsForecast.make(total: 100_000, now: half, year: 2026, target: 1_500_000, calendar: utc))
    #expect(short.reached == nil && short.yearEnd < 1_500_000)
    #expect(StatsForecast.make(total: 1, now: range.end, year: 2026, calendar: utc) == nil)
    #expect(StatsForecast.make(total: 2_000_000, now: half, year: 2026, target: 1_500_000, calendar: utc)?.perWeek == nil)
}

@Test func fitSportsMapToStatisticsGroups() {
    #expect(StatsCategory(fitSport: 12) == .crossCountrySkiing)
    #expect(StatsCategory(fitSport: 10, subSport: 20) == .strength)
    #expect(StatsCategory(fitSport: 10) == .other)
    #expect(StatsCategory(fitSport: 2, subSport: 6) == .cycling)
    #expect(StatsCategory(fitSport: 4, subSport: 14) == .rowing && StatsCategory(fitSport: 4) == .fitnessEquipment)
    #expect(StatsCategory(fitSport: 41) == .paddling && StatsCategory(fitSport: 14) == .alpineSkiing)
    #expect(StatsCategory(fitSport: 10, subSport: 43) == .yoga && StatsCategory(fitSport: 21) == .cycling)
}

@Test func longestStreakListsItsDays() {
    let entries = [entry("a", day(2026, 3, 1), minutes: 30, km: 5), entry("b", day(2026, 3, 2), minutes: 30, km: 5),
                   entry("c", day(2026, 3, 2), minutes: 20, km: 3), entry("d", day(2026, 3, 3), minutes: 30, km: 5),
                   entry("e", day(2026, 5, 1), minutes: 30, km: 5), entry("f", day(2026, 5, 2), minutes: 30, km: 5)]
    let year = YearSummary(year: 2026, entries: entries, calendar: utc)
    #expect(year.longestStreak == 3)
    #expect(year.longestStreakDays == [day(2026, 3, 1), day(2026, 3, 2), day(2026, 3, 3)].map { utc.startOfDay(for: $0) })
    #expect(year.entries(on: day(2026, 3, 2)).count == 2)
}

@Test func everydayDaysSumLikeEntriesAndGoalsStayReadable() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    func day(_ month: Int, _ day: Int) -> Date { calendar.date(from: DateComponents(year: 2026, month: month, day: day))! }
    let days = [StatsEntry(day: day(1, 1), steps: 4000, distanceMeters: 3000), StatsEntry(day: day(1, 2), steps: 8000, distanceMeters: nil),
                StatsEntry(day: day(3, 1), steps: nil, distanceMeters: 1000)]
    let summary = YearSummary(year: 2026, entries: days, calendar: calendar)
    #expect(summary.total(.steps) == 12_000)
    #expect(summary.dailyAverage(.steps) == 6000)
    #expect(summary.dailyAverage(.distance) == 2000)
    #expect(summary.dailyAverage(.energy) == nil)
    #expect(summary.monthly(.distance)[2] == 1000)
    #expect(summary.best(.steps)?.date == day(1, 2))
    #expect(YearSummary(year: 2026, entries: days, until: day(1, 2), calendar: calendar).total(.steps) == 4000)

    // Goals saved by earlier versions have no everyday field.
    let old = Data(#"{"id":"6F1B1E5C-3C7B-4B0B-9E55-0D6C1B0B7A11","year":2026,"metric":"distance","target":1000}"#.utf8)
    #expect(try JSONDecoder().decode(StatsGoal.self, from: old).isEveryday == false)
    let goal = StatsGoal(year: 2026, category: nil, metric: .steps, target: 3_000_000, everyday: true)
    let restored = try JSONDecoder().decode(StatsGoal.self, from: JSONEncoder().encode(goal))
    #expect(restored == goal && restored.statsMetric == .steps && restored.isEveryday)
}
