import FITgapCore
import StoreKit
import SwiftUI

/// The one-time purchase that lifts the limit of `FreeAllowance.limit` activities.
/// Customers of the former paid app keep everything without buying again.
@MainActor
final class Purchases: ObservableObject {
    static let productID = "org.fitgap.app.unlimited"
    /// Downloads of the paid app before this moment count as purchased. The price changes to free on the day before.
    static let paidUntil = Date(timeIntervalSince1970: 1_796_428_800) // 2026-12-05 00:00 UTC

    enum Status: String { case unlocked, limited }

    @Published private(set) var status: Status?
    @Published private(set) var allowance: FreeAllowance
    @Published private(set) var restoring = false
    var unlocked: Bool { ownBuild || status == .unlocked }
    /// Called once the purchase is confirmed, so activities left out so far load right away.
    var onUnlock: (() -> Void)?

    private let defaults: UserDefaults
    private let store: FreeAllowanceStore
    private let checksAppStore: Bool
    private var updates: Task<Void, Never>?
    private var updating: Task<Void, Never>?
    private static let statusKey = "purchaseStatus"
    /// Installed from Xcode on a device (development profile): the developer's own and self-built copies stay unlimited.
    /// App Store, TestFlight and App Review builds carry no profile. The scheme argument `-purchaseTesting YES` keeps
    /// the limit in such a build to try the purchase.
    private let ownBuild = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision") != nil
        && !UserDefaults.standard.bool(forKey: "purchaseTesting")

    init(defaults: UserDefaults = .standard, store: FreeAllowanceStore = FreeAllowanceStore(), checksAppStore: Bool = true) {
        self.defaults = defaults; self.store = store; self.checksAppStore = checksAppStore
        status = defaults.string(forKey: Self.statusKey).flatMap(Status.init)
        allowance = store.read()
    }

    /// Whether the free limit applies. Until the App Store has answered once, a library larger than the
    /// limit comes from the paid app and stays unlimited.
    func limits(loaded: Int) -> Bool {
        if ownBuild { return false }
        return switch status {
        case .unlocked: false
        case .limited: true
        case nil: loaded <= FreeAllowance.limit
        }
    }

    func use(_ key: ActivityKey) {
        guard !unlocked, !allowance.keys.contains(key), allowance.allows(key) else { return }
        allowance.use(key)
        store.write(allowance)
    }

    func start() {
        guard checksAppStore, updates == nil else { return }
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.update()
            }
        }
        Task {
            for await result in Transaction.unfinished {
                if case .verified(let transaction) = result { await transaction.finish() }
            }
        }
    }

    /// Waits for the App Store only while the status was never determined; otherwise it is renewed in the background.
    func prepare() async {
        if status == nil { await update() } else { Task { await update() } }
    }

    func update() async {
        guard checksAppStore else { return }
        if let updating { return await updating.value }
        let task = Task { await determine() }
        updating = task
        await task.value
        updating = nil
    }

    private func determine() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.productID == Self.productID, transaction.revocationDate == nil {
                return set(.unlocked)
            }
        }
        // Without an answer from the App Store the last known status stays.
        guard let result = try? await AppTransaction.shared else { return }
        // TestFlight, App Review and Xcode always start limited, so the purchase can be tried there.
        guard case .verified(let app) = result, app.environment == .production else { return set(.limited) }
        set(app.originalPurchaseDate < Self.paidUntil ? .unlocked : .limited)
    }

    private func set(_ new: Status) {
        let wasUnlocked = unlocked
        status = new
        defaults.set(new.rawValue, forKey: Self.statusKey)
        if new == .unlocked && !wasUnlocked { onUnlock?() }
    }

    func handle(_ verification: VerificationResult<StoreKit.Transaction>) async {
        if case .verified(let transaction) = verification { await transaction.finish() }
        await update()
    }

    func restore() async {
        restoring = true
        defer { restoring = false }
        try? await AppStore.sync()
        await update()
    }
}

/// Offered when the free activities are used up, and under "Accounts".
struct PurchaseForm: View {
    @ObservedObject var model: AppModel
    @ObservedObject var purchases: Purchases

    init(model: AppModel) { self.model = model; purchases = model.purchases }

    var body: some View {
        let waiting = model.waitingCount
        Form {
            if purchases.unlocked {
                Section { Label("Vollversion freigeschaltet", systemImage: "checkmark.seal") }
            } else {
                Section {
                    Group {
                        if waiting > 0 { WaitingRing(loaded: model.loadedCount, waiting: waiting) } else { PurchaseTitle() }
                    }
                    .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)
                Section {
                    PurchaseBenefit("Unbegrenzt laden", detail: "Alle Aktivitäten statt nur \(FreeAllowance.limit)", systemImage: "infinity")
                    PurchaseBenefit("Alles in Apple Health", detail: "Mit allen Messwerten und ohne Duplikate", systemImage: "heart.fill")
                    PurchaseBenefit("Vollständige Statistik", detail: "Jahre, Ziele und Bestwerte aus allen Trainings", systemImage: "chart.bar.fill")
                    PurchaseBenefit("Einmal zahlen", detail: "Kein Abo", systemImage: "checkmark.seal.fill")
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !purchases.unlocked {
                VStack {
                    ProductView(id: Purchases.productID)
                        .productViewStyle(PurchaseButtonStyle(waiting: waiting > 0))
                        .accessibilityIdentifier("purchase-product")
                    Button("Käufe wiederherstellen") { Task { await purchases.restore() } }
                        .buttonStyle(.borderless)
                        .controlSize(.large)
                        .disabled(purchases.restoring)
                        .accessibilityIdentifier("purchase-restore")
                }
                .scenePadding(.horizontal)
                .padding(.vertical)
                .background(.bar)
            }
        }
        .navigationTitle("Vollversion")
        .navigationBarTitleDisplayMode(.inline)
        .onInAppPurchaseCompletion { _, result in
            if case .success(.success(let verification)) = result { await purchases.handle(verification) }
        }
    }
}

/// How many activities the free limit still holds back.
private struct WaitingRing: View {
    let loaded: Int
    let waiting: Int
    @ScaledMetric(relativeTo: .largeTitle) private var size = 180

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle().stroke(.quaternary, lineWidth: 16)
                Circle().trim(from: 0, to: Double(loaded) / Double(loaded + waiting))
                    .stroke(.tint, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack {
                    Text(waiting, format: .number).font(.system(.largeTitle, design: .rounded, weight: .bold))
                    Text("warten noch").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .frame(width: size, height: size)
            Text("\(loaded) von \(loaded + waiting) Aktivitäten geladen")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
        }
        .padding(8)
        .accessibilityElement(children: .combine)
    }
}

/// Shown instead of the ring while no activity is waiting.
private struct PurchaseTitle: View {
    var body: some View {
        VStack(spacing: 16) {
            Image("PurchaseIcon")
                .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
                .accessibilityHidden(true)
            Text("FITgap Vollversion").font(.title.bold()).multilineTextAlignment(.center)
        }
    }
}

private struct PurchaseBenefit: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let systemImage: String

    init(_ title: LocalizedStringKey, detail: LocalizedStringKey, systemImage: String) {
        self.title = title; self.detail = detail; self.systemImage = systemImage
    }

    var body: some View {
        Label {
            VStack(alignment: .leading) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: systemImage).foregroundStyle(.tint)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One wide button with the App Store price; loading errors keep the system presentation.
private struct PurchaseButtonStyle: ProductViewStyle {
    let waiting: Bool

    func makeBody(configuration: Configuration) -> some View {
        switch configuration.state {
        case .success(let product):
            Button { configuration.purchase() } label: {
                // Resolved in the app's language; a plain key follows the locale of the App Store region here.
                Text(verbatim: waiting ? String(localized: "Alle laden für \(product.displayPrice)")
                                       : String(localized: "Für \(product.displayPrice) freischalten"))
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        case .loading:
            ProgressView().frame(maxWidth: .infinity)
        default:
            ProductView(configuration)
        }
    }
}

struct PurchaseSheet: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PurchaseForm(model: model)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        }
    }
}

/// One row under "Accounts" with the purchase state; opens the purchase.
struct PurchaseRow: View {
    let model: AppModel
    @ObservedObject var purchases: Purchases

    init(model: AppModel) { self.model = model; purchases = model.purchases }

    var body: some View {
        NavigationLink {
            PurchaseForm(model: model)
        } label: {
            LabeledContent("Vollversion", value: purchases.unlocked
                ? String(localized: "Freigeschaltet")
                : String(localized: "\(purchases.allowance.used) von \(FreeAllowance.limit) kostenlos"))
        }
        .accessibilityIdentifier("purchase-row")
    }
}
