import Charts
import FITgapCore
import SwiftUI

extension ActivityCharts.Channel {
    var title: String {
        switch self {
        case .heartRate: String(localized: "Herzfrequenz")
        case .power: String(localized: "Leistung")
        case .cadence: String(localized: "Trittfrequenz")
        case .speed: String(localized: "Geschwindigkeit")
        case .altitude: String(localized: "Höhe")
        }
    }

    var symbol: String {
        switch self {
        case .heartRate: "heart.fill"
        case .power: "bolt.fill"
        case .cadence: "arrow.triangle.2.circlepath"
        case .speed: "speedometer"
        case .altitude: "mountain.2.fill"
        }
    }

    /// Value in the unit the chart shows; only speed is stored differently.
    func plotted(_ value: Double) -> Double { self == .speed ? value * 3.6 : value }

    func formatted(_ value: Double) -> String {
        switch self {
        case .heartRate: String(localized: "\(Int(value.rounded())) S/min")
        case .cadence: String(localized: "\(Int(value.rounded())) U/min")
        case .power: ActivityFormat.integer(value) + " W"
        case .speed: ActivityFormat.speed(value) ?? ""
        case .altitude: ActivityFormat.meters(value)
        }
    }

    /// Low to high; speed runs from slow to fast like the map. No yellow, which vanishes on a light background.
    var colors: [Color] {
        switch self {
        case .heartRate, .power, .cadence: [.blue, .teal, .green, .orange, .red]
        case .speed: [.red, .orange, .green]
        case .altitude: [.green]
        }
    }
}

/// Measurements over distance or time, one at a time, with the altitude profile behind them.
struct ActivityCurveSection: View {
    /// Totals of the file or of Health, so the chart shows the same numbers as the rows below; the samples fill gaps.
    struct Totals {
        var average: Double?
        var ascent: Double?
        var maximum: Double?
    }
    enum Axis: String { case distance, time }

    let charts: ActivityCharts?
    /// Keeps the section's place while the file is read.
    let expected: Bool
    let totals: [ActivityCharts.Channel: Totals]
    @AppStorage("activityChartChannel") private var storedChannel = ActivityCharts.Channel.heartRate.rawValue
    @AppStorage("activityChartAxis") private var storedAxis = Axis.distance
    @State private var touched: ActivityCharts.Point?

    static func hasSeries(_ activity: ActivityRecord) -> Bool {
        guard activity.status == .available, let channels = activity.metrics?.richness?.channels else { return false }
        return !channels.isDisjoint(with: [.heartRate, .power, .cadence, .speed, .altitude])
    }

    private var channels: [ActivityCharts.Channel] { ActivityCharts.Channel.allCases.filter { charts?.series[$0] != nil } }
    private var channel: ActivityCharts.Channel? {
        channels.first { $0.rawValue == storedChannel } ?? channels.first
    }

    var body: some View {
        if let charts, let channel, let series = charts.series[channel] {
            let axis = charts.totalMeters == nil ? Axis.time : storedAxis
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    if channels.count > 1 {
                        Picker("Messwert", selection: Binding(get: { channel }, set: { storedChannel = $0.rawValue })) {
                            ForEach(channels) { Image(systemName: $0.symbol).accessibilityLabel($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("activity-chart-channel")
                    }
                    header(charts, channel, series)
                    ActivityCurveChart(charts: charts, channel: channel, series: series, axis: axis, touched: $touched)
                }
                .padding(.vertical, 6)
            } header: {
                HStack {
                    Text("Verlauf")
                    Spacer()
                    if charts.totalMeters != nil {
                        Picker("Achse", selection: $storedAxis) {
                            Text("Strecke").tag(Axis.distance)
                            Text("Zeit").tag(Axis.time)
                        }
                        .pickerStyle(.menu)
                        .textCase(nil)
                        .accessibilityIdentifier("activity-chart-axis")
                    }
                }
            }
        } else if expected {
            Section("Verlauf") {
                ProgressView().frame(maxWidth: .infinity).frame(height: 220)
            }
        }
    }

    /// Average and maximum; while the chart is touched, the values at that point, so nothing covers the line.
    private func header(_ charts: ActivityCharts, _ channel: ActivityCharts.Channel, _ series: ActivityCharts.Series) -> some View {
        let given = totals[channel]
        return VStack(alignment: .leading, spacing: 6) {
            Text(channel.title).font(.headline)
            HStack(alignment: .top) {
                if let touched {
                    let altitude = channel == .altitude ? nil : charts.series[.altitude]?.points
                        .min { abs($0.seconds - touched.seconds) < abs($1.seconds - touched.seconds) }
                    ChartNumber(title: altitude.map { String(localized: "Höhe \(ActivityFormat.meters($0.value))") } ?? channel.title,
                                value: channel.formatted(touched.value))
                    if let distance = ActivityFormat.distance(touched.meters) {
                        ChartNumber(title: ChartTime.clock(touched.seconds), value: distance)
                    } else {
                        ChartNumber(title: String(localized: "Zeit"), value: ChartTime.clock(touched.seconds))
                    }
                } else {
                    if channel == .altitude {
                        if let ascent = given?.ascent { ChartNumber(title: String(localized: "Anstieg"), value: channel.formatted(ascent)) }
                    } else {
                        ChartNumber(title: "Ø", value: channel.formatted(given?.average ?? series.average))
                    }
                    ChartNumber(title: String(localized: "Maximum"), value: channel.formatted(given?.maximum ?? series.maximum))
                }
            }
        }
    }
}

/// A value with its caption above a chart.
private struct ChartNumber: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title3.weight(.semibold)).monospacedDigit()
            Text(title).font(.caption).foregroundStyle(.secondary).monospacedDigit()
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct ActivityCurveChart: View {
    let charts: ActivityCharts
    let channel: ActivityCharts.Channel
    let series: ActivityCharts.Series
    let axis: ActivityCurveSection.Axis
    @Binding var touched: ActivityCharts.Point?
    @State private var selected: Double?

    private func x(_ point: ActivityCharts.Point) -> Double {
        axis == .distance ? (point.meters ?? 0) / 1000 : point.seconds
    }
    private var end: Double { axis == .distance ? (charts.totalMeters ?? 0) / 1000 : charts.totalSeconds }

    /// Room above and below, so flat series stay a line in the middle; only altitude may go below zero.
    private var domain: ClosedRange<Double> {
        let low = channel.plotted(series.points.map(\.low).min() ?? 0), high = channel.plotted(series.points.map(\.high).max() ?? 1)
        let pad = max((high - low) * 0.1, channel == .altitude ? 10 : 5)
        return (channel == .altitude ? low - pad : max(0, low - pad))...(high + pad)
    }

    /// Altitude scaled into the lowest quarter of the chart, as a backdrop without its own axis.
    private func backdrop(_ domain: ClosedRange<Double>) -> [(point: ActivityCharts.Point, y: Double)] {
        guard channel != .altitude, let altitude = charts.series[.altitude],
              let low = altitude.points.map(\.value).min(), let high = altitude.points.map(\.value).max(), high > low else { return [] }
        let height = (domain.upperBound - domain.lowerBound) * 0.25
        return altitude.points.map { ($0, domain.lowerBound + height * (0.15 + 0.85 * ($0.value - low) / max(high - low, 20))) }
    }

    private var showsBand: Bool { channel == .power || channel == .cadence }

    var body: some View {
        let domain = domain
        let gradient = LinearGradient(colors: channel.colors, startPoint: .bottom, endPoint: .top)
        Chart {
            ForEach(backdrop(domain), id: \.point.id) { item in
                AreaMark(x: .value("x", x(item.point)), yStart: .value("y", domain.lowerBound), yEnd: .value("y", item.y),
                         series: .value("Serie", "altitude-\(item.point.segment)"))
                    .foregroundStyle(Color.secondary.opacity(0.25))
            }
            if showsBand {
                ForEach(series.points) { point in
                    AreaMark(x: .value("x", x(point)), yStart: .value("y", channel.plotted(point.low)),
                             yEnd: .value("y", channel.plotted(point.high)), series: .value("Serie", "band-\(point.segment)"))
                        .foregroundStyle(gradient.opacity(0.25))
                        .alignsMarkStylesWithPlotArea()
                }
            }
            ForEach(series.points) { point in
                LineMark(x: .value("x", x(point)), y: .value("y", channel.plotted(point.value)),
                         series: .value("Serie", "line-\(point.segment)"))
                    .foregroundStyle(gradient)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .alignsMarkStylesWithPlotArea()
            }
            if channel != .altitude {
                RuleMark(y: .value("y", channel.plotted(series.average)))
                    .foregroundStyle(Color.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
            if let selected, let point = nearest(selected, series.points) {
                RuleMark(x: .value("x", x(point)))
                    .foregroundStyle(Color.secondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                PointMark(x: .value("x", x(point)), y: .value("y", channel.plotted(point.value)))
                    .foregroundStyle(Color.primary)
            }
        }
        .chartLegend(.hidden)
        .chartXScale(domain: 0...max(end, 0.001))
        .chartYScale(domain: domain)
        .chartXAxis {
            if axis == .distance {
                AxisMarks(values: .automatic(desiredCount: 5)) { mark in
                    AxisGridLine()
                    AxisValueLabel {
                        if let km = mark.as(Double.self) { Text(verbatim: "\(km.formatted(.number.precision(.fractionLength(0...1)))) km") }
                    }
                }
            } else {
                AxisMarks(values: ChartTime.ticks(charts.totalSeconds)) { mark in
                    AxisGridLine()
                    AxisValueLabel { if let seconds = mark.as(Double.self) { Text(verbatim: ChartTime.clock(seconds)) } }
                }
            }
        }
        .chartYAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
        .chartXSelection(value: $selected)
        .onChange(of: selected) { _, position in touched = position.flatMap { nearest($0, series.points) } }
        .frame(height: 220)
        .accessibilityLabel(Text(channel.title))
    }

    private func nearest(_ position: Double, _ points: [ActivityCharts.Point]) -> ActivityCharts.Point? {
        points.min { abs(x($0) - position) < abs(x($1) - position) }
    }
}

/// Time distribution, best averages by duration and, with a threshold in the file, the time in power zones.
struct PowerChartSections: View {
    let power: ActivityCharts.Power?

    var body: some View {
        if let power {
            Section("Leistungsverteilung") { PowerDistributionChart(power: power).padding(.vertical, 6) }
            Section("Leistungskurve") { PowerCurveChart(power: power).padding(.vertical, 6) }
            if !power.zones.isEmpty {
                Section("Leistungszonen") {
                    let total = max(1, power.zones.reduce(0) { $0 + $1.seconds })
                    ForEach(power.zones) { zone in zoneRow(zone, share: Double(zone.seconds) / Double(total)) }
                }
            }
        }
    }

    private func zoneRow(_ zone: ActivityCharts.Zone, share: Double) -> some View {
        let lower = ActivityFormat.integer(zone.lower)
        let range = zone.upper.map { "\(lower) – \(ActivityFormat.integer($0)) W" } ?? "> \(lower) W"
        return VStack(alignment: .leading, spacing: 6) {
            LabeledContent {
                Text(verbatim: "\(ChartTime.clock(Double(zone.seconds))) · \(share.formatted(.percent.precision(.fractionLength(0))))")
                    .monospacedDigit()
            } label: {
                Text("Zone \(zone.number)")
                Text(verbatim: range)
            }
            ProgressView(value: share).tint(Self.zoneColors[(zone.number - 1) % Self.zoneColors.count])
        }
        .accessibilityElement(children: .combine)
    }

    static let zoneColors: [Color] = [.gray, .blue, .green, .yellow, .orange, .red, .purple]
}

private struct PowerDistributionChart: View {
    let power: ActivityCharts.Power
    @State private var selected: Double?

    private var width: Double { Double(ActivityCharts.binWidth) }

    private var touched: ActivityCharts.Bin? {
        selected.flatMap { watts in power.distribution.first { Double($0.watts) <= watts && watts < Double($0.watts) + width } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let touched {
                ChartNumber(title: ChartTime.clock(Double(touched.seconds)),
                            value: "\(touched.watts) – \(touched.watts + ActivityCharts.binWidth) W")
            } else if let weighted = power.weighted {
                ChartNumber(title: String(localized: "Gewichteter Ø"), value: "\(ActivityFormat.integer(weighted)) W")
            }
            chart
        }
    }

    private var chart: some View {
        Chart {
            ForEach(power.distribution) { bin in
                RectangleMark(xStart: .value("Leistung", Double(bin.watts) + width * 0.12),
                              xEnd: .value("Leistung", Double(bin.watts) + width * 0.88),
                              yStart: .value("Zeit", 0), yEnd: .value("Zeit", Double(bin.seconds) / 60))
                    .foregroundStyle(color(bin))
                    .opacity(touched == nil || touched == bin ? 1 : 0.4)
                    .cornerRadius(2)
            }
            if let weighted = power.weighted {
                RuleMark(x: .value("Leistung", weighted))
                    .foregroundStyle(Color.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }
        }
        .chartXScale(domain: 0...(Double(power.distribution.last?.watts ?? 0) + width))
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) { mark in
                AxisGridLine()
                AxisValueLabel { if let watts = mark.as(Double.self) { Text(verbatim: "\(ActivityFormat.integer(watts)) W") } }
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { mark in
                AxisGridLine()
                AxisValueLabel { if let minutes = mark.as(Double.self) { Text(verbatim: ChartTime.clock(minutes * 60)) } }
            }
        }
        .chartXSelection(value: $selected)
        .frame(height: 220)
        .accessibilityLabel(Text("Leistungsverteilung"))
    }

    /// Zone colours when the file has a threshold, otherwise the power colour.
    private func color(_ bin: ActivityCharts.Bin) -> Color {
        let middle = Double(bin.watts) + width / 2
        guard let zone = power.zones.last(where: { $0.lower <= middle }) else { return .purple }
        return PowerChartSections.zoneColors[(zone.number - 1) % PowerChartSections.zoneColors.count]
    }
}

private struct PowerCurveChart: View {
    let power: ActivityCharts.Power
    @State private var selected: Double?

    private var touched: ActivityCharts.Best? {
        guard let selected, selected > 0 else { return nil }
        return power.curve.min { abs(log(Double($0.seconds) / selected)) < abs(log(Double($1.seconds) / selected)) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let best = touched ?? power.curve.first {
                ChartNumber(title: touched == nil ? String(localized: "Maximum") : ChartTime.clock(Double(best.seconds)),
                            value: "\(ActivityFormat.integer(best.watts)) W")
            }
            chart
        }
    }

    private var chart: some View {
        let end = Double(power.curve.last?.seconds ?? 2)
        return Chart {
            ForEach(power.curve) { best in
                LineMark(x: .value("Dauer", Double(best.seconds)), y: .value("Leistung", best.watts))
                    .foregroundStyle(.purple)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.monotone)
            }
            if let threshold = power.threshold {
                RuleMark(y: .value("Leistung", threshold))
                    .foregroundStyle(.orange)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 3]))
                    .annotation(position: .top, alignment: .trailing) {
                        Text(verbatim: "FTP \(ActivityFormat.integer(threshold)) W").font(.caption2.weight(.semibold)).foregroundStyle(.orange)
                    }
            }
            if let touched {
                RuleMark(x: .value("Dauer", Double(touched.seconds)))
                    .foregroundStyle(Color.secondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                PointMark(x: .value("Dauer", Double(touched.seconds)), y: .value("Leistung", touched.watts)).foregroundStyle(.purple)
            }
        }
        .chartXScale(domain: 1...max(end, 2), type: .log)
        .chartXAxis {
            AxisMarks(values: [1, 10, 60, 300, 1200, 3600, 14_400].filter { $0 <= end }) { mark in
                AxisGridLine()
                AxisValueLabel { if let seconds = mark.as(Double.self) { Text(verbatim: ChartTime.clock(seconds)) } }
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { mark in
                AxisGridLine()
                AxisValueLabel { if let watts = mark.as(Double.self) { Text(verbatim: "\(ActivityFormat.integer(watts)) W") } }
            }
        }
        .chartXSelection(value: $selected)
        .frame(height: 220)
        .accessibilityLabel(Text("Leistungskurve"))
    }
}

private enum ChartTime {
    /// 0:45, 12:30 or 1:05:00.
    static func clock(_ seconds: Double) -> String {
        Duration.seconds(seconds.rounded()).formatted(seconds.rounded() < 3600 ? .time(pattern: .minuteSecond) : .time(pattern: .hourMinuteSecond))
    }

    /// At most six even marks at usual clock steps.
    static func ticks(_ total: Double) -> [Double] {
        let steps: [Double] = [10, 30, 60, 120, 300, 600, 900, 1800, 3600, 7200, 14_400, 43_200, 86_400]
        let step = steps.first { total / $0 <= 5 } ?? total / 5
        return Array(stride(from: 0, through: total, by: step))
    }
}
