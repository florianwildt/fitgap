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
    @ObservedObject var purchases: Purchases

    var body: some View {
        Form {
            if purchases.unlocked {
                Section { Label("Vollversion freigeschaltet", systemImage: "checkmark.seal") }
            } else {
                Section {
                    LabeledContent("Kostenlose Aktivitäten",
                                   value: String(localized: "\(purchases.allowance.used) von \(FreeAllowance.limit)"))
                }
                Section {
                    ProductView(id: Purchases.productID)
                        .accessibilityIdentifier("purchase-product")
                }
                Section {
                    Button("Käufe wiederherstellen", systemImage: "arrow.clockwise") { Task { await purchases.restore() } }
                        .disabled(purchases.restoring)
                        .accessibilityIdentifier("purchase-restore")
                }
            }
        }
        .navigationTitle("Vollversion")
        .onInAppPurchaseCompletion { _, result in
            if case .success(.success(let verification)) = result { await purchases.handle(verification) }
        }
    }
}

struct PurchaseSheet: View {
    @ObservedObject var purchases: Purchases
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PurchaseForm(purchases: purchases)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        }
    }
}

/// One row under "Accounts" with the purchase state; opens the purchase.
struct PurchaseRow: View {
    @ObservedObject var purchases: Purchases

    var body: some View {
        NavigationLink {
            PurchaseForm(purchases: purchases)
        } label: {
            LabeledContent("Vollversion", value: purchases.unlocked
                ? String(localized: "Freigeschaltet")
                : String(localized: "\(purchases.allowance.used) von \(FreeAllowance.limit) kostenlos"))
        }
        .accessibilityIdentifier("purchase-row")
    }
}
