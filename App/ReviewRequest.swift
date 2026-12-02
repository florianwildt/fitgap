import StoreKit
import SwiftUI

/// Hands a pending rating request to the system dialog once the app is in the foreground.
/// iOS decides whether the dialog really appears and limits it to a few times a year.
struct ReviewRequest: ViewModifier {
    @ObservedObject var model: AppModel
    @Environment(\.requestReview) private var requestReview
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content
            .onChange(of: model.reviewPending) { _, _ in ask() }
            .onChange(of: phase) { _, _ in ask() }
    }

    private func ask() {
        guard model.reviewPending, phase == .active else { return }
        model.reviewRequested()
        requestReview()
    }
}
