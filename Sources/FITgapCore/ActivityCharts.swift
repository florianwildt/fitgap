import Foundation

/// Chart data of one activity: measurement series over time and distance, and the power analysis.
/// Everything is derived from the recorded samples; gaps and pauses stay gaps and are never interpolated.
public struct ActivityCharts: Sendable, Equatable {
    public enum Channel: String, CaseIterable, Sendable, Identifiable {
        case heartRate, power, cadence, speed, altitude
        public var id: String { rawValue }
    }

    /// Samples of a short stretch, averaged for drawing; `low` and `high` keep their real extremes.
    public struct Point: Sendable, Equatable, Identifiable {
        public let id: Int
        /// Seconds since the first record, pauses included.
        public let seconds: Double
        public let meters: Double?
        public let value: Double
        public let low: Double
        public let high: Double
        /// Points of one segment are connected; a pause or a longer gap starts a new one.
        public let segment: Int
    }

    public struct Series: Sendable, Equatable {
        public let points: [Point]
        public let average: Double
        public let maximum: Double
    }

    public struct Bin: Sendable, Equatable, Identifiable {
        /// Lower bound in watts.
        public let watts: Int
        public let seconds: Int
        public var id: Int { watts }
    }

    public struct Best: Sendable, Equatable, Identifiable {
        public let seconds: Int
        public let watts: Double
        public var id: Int { seconds }
    }

    public struct Zone: Sendable, Equatable, Identifiable {
        public let number: Int
        /// Lower bound in watts; the zone ends where the next one starts.
        public let lower: Double
        public let upper: Double?
        public let seconds: Int
        public var id: Int { number }
    }

    public struct Power: Sendable, Equatable {
        public let distribution: [Bin]
        /// Highest average power by duration.
        public let curve: [Best]
        /// Weighted average (normalized power).
        public let weighted: Double?
        /// Threshold power stored in the file.
        public let threshold: Double?
        /// The seven usual zones relative to the threshold; empty without one.
        public let zones: [Zone]
    }

    public private(set) var series: [Channel: Series] = [:]
    public private(set) var power: Power?
    public private(set) var totalSeconds = 0.0
    /// Nil without recorded distance.
    public private(set) var totalMeters: Double?

    public static let binWidth = 25
    /// Longest gap a connected line bridges.
    static let lineGap = 60.0

    public init(_ activity: FITActivity) {
        let session = activity.sessions.count == 1 ? activity.sessions[0] : nil
        self.init(records: activity.records, timerEvents: activity.timerEvents,
                  threshold: activity.sessions.lazy.compactMap(\.thresholdPower).first { $0 > 0 },
                  weighted: session?.normalizedPower)
    }

    public init(records unsorted: [FITActivity.Record], timerEvents: [FITActivity.TimerEvent] = [],
                threshold: Double? = nil, weighted: Double? = nil, pointLimit: Int = 240) {
        let records = unsorted.sorted { $0.date < $1.date }
        guard let start = records.first?.date, let end = records.last?.date, end > start else { return }
        totalSeconds = end.timeIntervalSince(start)
        let seconds = records.map { $0.date.timeIntervalSince(start) }
        let distances = Self.distances(records, seconds)
        totalMeters = distances?.last
        let stops = timerEvents.filter { !$0.running }.map { $0.date.timeIntervalSince(start) }.sorted()
        let width = max(1, totalSeconds / Double(max(1, pointLimit)))

        for channel in Channel.allCases {
            let samples: [(index: Int, value: Double)] = channel == .speed
                ? Self.speeds(records, seconds)
                : records.indices.compactMap { index in Self.value(channel, records[index]).map { (index, $0) } }
            if let built = Self.series(samples, seconds, distances, stops, width), Self.isUseful(channel, built) { series[channel] = built }
        }
        power = Self.power(records, seconds, stops, total: totalSeconds, threshold: threshold, weighted: weighted)
    }

    /// Sensors that only report zero, or a level altitude indoors, give no chart worth showing.
    private static func isUseful(_ channel: Channel, _ series: Series) -> Bool {
        guard channel == .altitude else { return series.maximum > 0 }
        let low = series.points.map(\.low).min() ?? 0, high = series.points.map(\.high).max() ?? 0
        return high - low >= 1
    }

    private static func value(_ channel: Channel, _ record: FITActivity.Record) -> Double? {
        switch channel {
        case .heartRate: record.heartRate.flatMap { $0 > 0 ? $0 : nil }
        case .power: record.power
        case .cadence: record.cadence
        case .speed: record.speed
        case .altitude: record.altitudeMeters
        }
    }

    /// Recorded speed, or the one following from the distance when the file has none.
    private static func speeds(_ records: [FITActivity.Record], _ seconds: [Double]) -> [(index: Int, value: Double)] {
        let recorded = records.indices.compactMap { index in records[index].speed.map { (index: index, value: $0) } }
        guard recorded.isEmpty else { return recorded }
        var result: [(index: Int, value: Double)] = []
        var previous: Int?
        for index in records.indices {
            guard let meters = records[index].distanceMeters else { continue }
            if let last = previous, seconds[index] > seconds[last] {
                result.append((index, max(0, meters - records[last].distanceMeters!) / (seconds[index] - seconds[last])))
            }
            previous = index
        }
        return result
    }

    /// Distance at every record, never falling; between two recorded distances it grows evenly, since only the axis uses it.
    private static func distances(_ records: [FITActivity.Record], _ seconds: [Double]) -> [Double]? {
        var known: [(index: Int, meters: Double)] = []
        for index in records.indices {
            if let meters = records[index].distanceMeters { known.append((index, max(meters, known.last?.meters ?? 0))) }
        }
        guard let first = known.first, let last = known.last, last.meters > first.meters else { return nil }
        var result = [Double](repeating: first.meters, count: records.count)
        for (a, b) in zip(known, known.dropFirst()) {
            let span = seconds[b.index] - seconds[a.index]
            for index in a.index...b.index {
                let share = span > 0 ? (seconds[index] - seconds[a.index]) / span : 1
                result[index] = a.meters + (b.meters - a.meters) * share
            }
        }
        for index in last.index..<records.count { result[index] = last.meters }
        return result
    }

    /// Whether the timer stopped after `from` and before `to`.
    private static func paused(_ stops: [Double], from: Double, to: Double, next: inout Int) -> Bool {
        while next < stops.count, stops[next] < from { next += 1 }
        return next < stops.count && stops[next] < to
    }

    private static func series(_ samples: [(index: Int, value: Double)], _ seconds: [Double], _ distances: [Double]?,
                               _ stops: [Double], _ width: Double) -> Series? {
        guard samples.count > 1 else { return nil }
        var points: [Point] = []
        var bucket: [(index: Int, value: Double)] = []
        var segment = 0, current = -1, stop = 0
        var weightedSum = 0.0, weight = 0.0, maximum = -Double.infinity

        func flush() {
            guard !bucket.isEmpty else { return }
            let count = Double(bucket.count), values = bucket.map(\.value)
            points.append(Point(id: points.count, seconds: bucket.reduce(0) { $0 + seconds[$1.index] } / count,
                                meters: distances.map { all in bucket.reduce(0) { $0 + all[$1.index] } / count },
                                value: values.reduce(0, +) / count, low: values.min()!, high: values.max()!, segment: segment))
            bucket = []
        }

        for (position, sample) in samples.enumerated() {
            let time = seconds[sample.index]
            maximum = max(maximum, sample.value)
            if position > 0 {
                let last = samples[position - 1], before = seconds[last.index]
                if time - before > lineGap || paused(stops, from: before, to: time, next: &stop) {
                    flush()
                    segment += 1
                } else {
                    weightedSum += last.value * (time - before)
                    weight += time - before
                }
            }
            let index = Int(time / width)
            if index != current { flush(); current = index }
            bucket.append(sample)
        }
        flush()
        guard points.count > 1 else { return nil }
        let average = weight > 0 ? weightedSum / weight : samples.reduce(0) { $0 + $1.value } / Double(samples.count)
        return Series(points: points, average: average, maximum: maximum)
    }

    private static func power(_ records: [FITActivity.Record], _ seconds: [Double], _ stops: [Double], total: Double,
                              threshold: Double?, weighted: Double?) -> Power? {
        // A broken clock must not allocate years of seconds.
        guard total < 7 * 86_400 else { return nil }
        let samples = records.indices.compactMap { index in records[index].power.map { (time: seconds[index], watts: max(0, $0)) } }
        guard samples.count > 1, samples.contains(where: { $0.watts > 0 }) else { return nil }

        // A value counts until the next one; files recording at longer intervals get a longer limit.
        let intervals = zip(samples, samples.dropFirst()).map { $1.time - $0.time }.sorted()
        let hold = min(lineGap, max(10, 2 * intervals[intervals.count / 2]))

        // One value per second; seconds without a value stay nil.
        var timeline = [Double?](repeating: nil, count: Int(total) + 1)
        var stop = 0
        for (position, sample) in samples.enumerated() {
            let first = Int(sample.time)
            var end = first + 1
            if position + 1 < samples.count {
                let next = samples[position + 1].time
                if next - sample.time <= hold, !paused(stops, from: sample.time, to: next, next: &stop) { end = max(end, Int(next)) }
            }
            for second in first..<min(end, timeline.count) { timeline[second] = sample.watts }
        }
        let recorded = timeline.compactMap { $0 }

        var counts: [Int: Int] = [:]
        for watts in recorded { counts[Int(watts) / binWidth, default: 0] += 1 }
        let distribution = (0...(counts.keys.max() ?? 0)).map { Bin(watts: $0 * binWidth, seconds: counts[$0] ?? 0) }

        // Pauses count as zero, so a long effort is never stitched together from separate ones.
        var sums = [0.0]
        sums.reserveCapacity(timeline.count + 1)
        for watts in timeline { sums.append(sums.last! + (watts ?? 0)) }
        let usual = [1, 2, 5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240, 300, 360, 480, 600, 900, 1200, 1800, 2700, 3600,
                     5400, 7200, 10_800, 14_400, 18_000, 21_600, 28_800, 36_000, 43_200, 64_800, 86_400]
        let durations = usual.filter { $0 < timeline.count } + [timeline.count]
        let curve = durations.map { length in
            var best = 0.0
            for end in length..<sums.count { best = max(best, sums[end] - sums[end - length]) }
            return Best(seconds: length, watts: best / Double(length))
        }

        var zones: [Zone] = []
        if let threshold, threshold > 0 {
            let bounds = [0, 0.55, 0.75, 0.9, 1.05, 1.2, 1.5].map { $0 * threshold }
            var times = [Int](repeating: 0, count: bounds.count)
            for watts in recorded { times[bounds.lastIndex { watts >= $0 } ?? 0] += 1 }
            zones = bounds.indices.map {
                Zone(number: $0 + 1, lower: bounds[$0], upper: $0 + 1 < bounds.count ? bounds[$0 + 1] : nil, seconds: times[$0])
            }
        }
        return Power(distribution: distribution, curve: curve, weighted: weighted ?? normalized(recorded),
                     threshold: threshold, zones: zones)
    }

    /// Fourth-power mean of the 30-second rolling average.
    private static func normalized(_ watts: [Double]) -> Double? {
        let window = 30
        guard watts.count >= window else { return nil }
        var sum = watts[..<window].reduce(0, +), total = 0.0
        for end in window...watts.count {
            total += pow(sum / Double(window), 4)
            if end < watts.count { sum += watts[end] - watts[end - window] }
        }
        return pow(total / Double(watts.count - window + 1), 0.25)
    }
}
