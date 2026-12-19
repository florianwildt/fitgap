import FITgapCore
import SwiftUI

/// Read-only summary of the cached session metrics; values missing in the FIT are hidden.
struct ActivityDetailView: View {
    @ObservedObject var model: AppModel
    let initial: ActivityRecord
    @State private var confirmOverlap = false
    @State private var route: [FITActivity.Coordinate] = []
    @State private var routeRead = false
    @State private var charts: ActivityCharts?
    /// The file version being read; a result counts while it is still the wanted one, even if the view's task was cancelled.
    @State private var loadingID: String?
    @StateObject private var photos = ActivityPhotos()
    @State private var photosReload = 0

    // Follow the live record so recalculated metrics or a new sharing mark appear immediately.
    private var activity: ActivityRecord { model.activities.first { $0.key == initial.key } ?? initial }
    private var metrics: ActivityMetrics? { activity.metrics }

    var body: some View {
        List {
            RouteSection(activity: activity, route: route, read: routeRead, photos: photos)
            PhotoSection(photos: photos) { photosReload += 1 }
            ActivityCurveSection(charts: charts, expected: !routeRead && ActivityCurveSection.hasSeries(activity), totals: [
                .heartRate: .init(average: metrics?.averageHeartRate, maximum: metrics?.maximumHeartRate),
                .power: .init(average: metrics?.averagePowerWatts, maximum: metrics?.maximumPowerWatts),
                .cadence: .init(average: metrics?.averageCadence, maximum: metrics?.maximumCadence),
                .speed: .init(average: metrics?.averageSpeedMetersPerSecond, maximum: metrics?.maximumSpeedMetersPerSecond),
                .altitude: .init(ascent: metrics?.ascentMeters, maximum: metrics?.maximumAltitudeMeters)
            ])
            Section {
                row("Sportart", sport)
                row("Start", activity.date?.formatted(.dateTime.day().month(.abbreviated).year().hour().minute()))
                row("Quelle", activity.source.title)
            }
            Section {
                if let ascent = metrics?.ascentMeters, let descent = metrics?.descentMeters {
                    LabeledContent("Höhenmeter", value: "↑ \(ActivityFormat.meters(ascent)) / ↓ \(ActivityFormat.meters(descent))")
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Höhenmeter: Anstieg \(ActivityFormat.meters(ascent)), Abstieg \(ActivityFormat.meters(descent))")
                } else {
                    row("Anstieg", metrics?.ascentMeters.map(ActivityFormat.meters))
                    row("Abstieg", metrics?.descentMeters.map(ActivityFormat.meters))
                }
                if let low = metrics?.minimumAltitudeMeters, let high = metrics?.maximumAltitudeMeters {
                    row("Höhe", "\(ActivityFormat.meters(low)) – \(ActivityFormat.meters(high))")
                }
            }
            Section {
                row("Strecke", ActivityFormat.distance(metrics?.distanceMeters))
                row("Dauer", (metrics?.timerSeconds ?? activity.duration).map(ActivityFormat.duration))
                if let elapsed = metrics?.elapsedSeconds, abs(elapsed - (metrics?.timerSeconds ?? elapsed)) >= 1 {
                    row("Gesamtzeit", ActivityFormat.duration(elapsed))
                }
                row("Ø Geschwindigkeit", ActivityFormat.speed(metrics?.averageSpeedMetersPerSecond))
                row("Max. Geschwindigkeit", ActivityFormat.speed(metrics?.maximumSpeedMetersPerSecond))
                row("Kalorien", metrics?.energyKilocalories.map { ActivityFormat.integer($0) + " kcal" })
            } footer: {
                if metrics == nil { Text("Kennzahlen erscheinen, sobald die FIT-Datei offline verfügbar ist.") }
            }
            Section {
                row("Ø Herzfrequenz", metrics?.averageHeartRate.map(heartRate))
                row("Max. Herzfrequenz", metrics?.maximumHeartRate.map(heartRate))
                row("Ø Trittfrequenz", metrics?.averageCadence.map(cadence))
                row("Max. Trittfrequenz", metrics?.maximumCadence.map(cadence))
                row("Ø Leistung", metrics?.averagePowerWatts.map { ActivityFormat.integer($0) + " W" })
                row("Max. Leistung", metrics?.maximumPowerWatts.map { ActivityFormat.integer($0) + " W" })
            }
            PowerChartSections(power: charts?.power)
            if model.healthAvailable {
                Section {
                    if let health = activity.health {
                        if let existing = health.existingSource {
                            LabeledContent("Apple Health", value: String(localized: "Bereits vorhanden (\(existing))"))
                            if existing != "FITgap" {
                                Button("Trotzdem in Health sichern", systemImage: "heart") { confirmOverlap = true }
                                    .disabled(activity.status != .available || model.busy || model.switchingMode)
                                    .accessibilityIdentifier("health-export-anyway")
                            }
                        } else {
                            row("In Health gesichert", health.date.formatted(date: .abbreviated, time: .shortened))
                        }
                    } else {
                        Button("In Health sichern", systemImage: "heart") { model.exportToHealth([activity]) }
                            .disabled(activity.status != .available || model.busy || model.switchingMode)
                            .accessibilityIdentifier("health-export")
                    }
                } header: {
                    Text("Apple Health")
                } footer: {
                    if activity.health == nil {
                        Text("Sichert das Training mit allen Messwerten, Runden, Pausen und Route. Liegt in Health schon ein Training für diesen Zeitraum, wird nichts geschrieben.")
                    }
                }
            }
            Section {
                if activity.status != .available { row("Datei", activity.status.title) }
                row("Messreihen", metrics?.richness.map { String($0.channels.count + $0.developerFields) })
                row("Zuletzt geteilt", activity.sharedAt?.formatted(date: .abbreviated, time: .shortened))
            }
            let copies = model.duplicates.alternatives[activity.key] ?? []
            if !copies.isEmpty {
                Section {
                    ForEach(copies, id: \.self) { key in
                        if let copy = model.activities.first(where: { $0.key == key }) { CopyRow(model: model, copy: copy) }
                    }
                } header: {
                    Text("Weitere Quellen")
                } footer: {
                    Text("Dieselbe Aktivität liegt bei mehreren Quellen. FITgap zeigt, teilt und sichert die Datei mit den meisten Messreihen und Kennzahlen; die übrigen bleiben gespeichert.")
                }
            }
        }
        .alert("Trotzdem in Health sichern?", isPresented: $confirmOverlap) {
            Button("Abbrechen", role: .cancel) {}
            Button("Sichern") { model.exportToHealthDespiteOverlap(activity) }
        } message: {
            Text("In Apple Health liegt bereits ein Training von \(activity.health?.existingSource ?? "") für diesen Zeitraum. Es entsteht ein zweites Training; Aktivitätsringe und Statistiken können doppelt zählen.")
        }
        .modifier(HealthExportStatus(model: model))
        .task(id: RouteSection.loadID(activity, model: model)) {
            let id = RouteSection.loadID(activity, model: model)
            loadingID = id
            route = []
            charts = nil
            routeRead = false
            // The list's stored preview shows at once; the full route then replaces it for zooming in.
            if let preview = await RouteThumbnails.shared.route(activity, library: model.library), loadingID == id {
                route = preview
            }
            let full = await RouteSection.load(activity, model: model)
            guard loadingID == id else { return }
            if full.route.count > 1 { route = full.route }
            charts = full.charts
            routeRead = true
        }
        .task(id: "\(model.libraryGeneration)-\(activity.id)-\(photosReload)") { await loadPhotos() }
        // Access may have changed in Settings.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in photosReload += 1 }
        .onDisappear { photos.removeFiles() }
        .photoViewer($photos.listPreview, in: photos.previewURLs)
        .navigationTitle(activity.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Photos of the activity's time span; placed on the map only for real routes, not for virtual worlds.
    private func loadPhotos() async {
        let record = activity
        guard let start = record.date else { return await photos.load(DateInterval(start: .distantPast, duration: 0), onMap: false) { [] } }
        let seconds = metrics?.elapsedSeconds ?? metrics?.timerSeconds ?? record.duration ?? 0
        let library = model.library
        await photos.load(DateInterval(start: start, duration: max(0, seconds)),
                          onMap: RouteThumbnail.hasRoute(record) && !RouteSection.isVirtual(record)) {
            await Task.detached(priority: .userInitiated) { (try? library.activity(for: record))?.track() ?? [] }.value
        }
    }

    @ViewBuilder private func row(_ title: LocalizedStringKey, _ value: String?) -> some View {
        if let value { LabeledContent(title, value: value) }
    }

    private func heartRate(_ value: Double) -> String { String(localized: "\(Int(value.rounded())) S/min") }
    private func cadence(_ value: Double) -> String { String(localized: "\(Int(value.rounded())) U/min") }

    /// Unknown sport values stay hidden.
    private var sport: String? { ActivityKind(metrics)?.title }
}

/// Another source's copy of the shown activity, with what its file holds or a way to load it.
private struct CopyRow: View {
    @ObservedObject var model: AppModel
    let copy: ActivityRecord

    var body: some View {
        if copy.status == .available {
            LabeledContent(copy.source.title, value: copy.metrics?.richness.map {
                String(localized: "\($0.channels.count + $0.developerFields) Messreihen")
            } ?? copy.status.title)
        } else if model.connected.contains(copy.source) && copy.status != .unavailable {
            Button {
                model.download(copy)
            } label: {
                LabeledContent(copy.source.title) { Label("Laden", systemImage: "arrow.down") }
            }
            .disabled(model.busy || model.switchingMode)
        } else {
            LabeledContent(copy.source.title, value: copy.status.title)
        }
    }
}

/// Shared formatting for activity rows and details.
enum ActivityFormat {
    static func integer(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0))) }
    static func meters(_ value: Double) -> String { integer(value) + " m" }

    static func distance(_ meters: Double?) -> String? {
        meters.map { ($0 / 1000).formatted(.number.precision(.fractionLength(2))) + " km" }
    }
    static func speed(_ metersPerSecond: Double?) -> String? {
        metersPerSecond.map { ($0 * 3.6).formatted(.number.precision(.fractionLength(2))) + " km/h" }
    }
    static func duration(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds >= 0 else { return String(localized: "unbekannt") }
        return Duration.seconds(seconds.rounded()).formatted(.time(pattern: .hourMinuteSecond))
    }
}
