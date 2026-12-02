import Foundation
import ManagedSettings

/// Handles taps on the pause screen's buttons.
///
/// Step 1 screen: primary = "Out of habit, close it", secondary = "I need it"
/// Step 2 screen: primary = "Yes, N minutes",          secondary = "No, close it"
class ShieldActionExtension: ShieldActionDelegate {
    override func handle(action: ShieldAction, for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    private func respond(to action: ShieldAction) -> ShieldActionResponse {
        let state = SharedState.shared
        let confirming = state.isConfirmPending

        switch (action, confirming) {
        case (.primaryButtonPressed, false):
            // "Out of habit, close it" — a win.
            state.resistedToday += 1
            return .close

        case (.secondaryButtonPressed, false):
            // "I need it" — show the confirmation screen.
            state.confirmPendingUntil = Date().addingTimeInterval(60)
            return .defer

        case (.primaryButtonPressed, true):
            // "Yes, N minutes" — unlock.
            state.confirmPendingUntil = nil
            do {
                try Shield.temporarilyUnlock(minutes: state.unlockMinutes)
                state.unlocksToday += 1
                return .none
            } catch {
                return .close
            }

        case (.secondaryButtonPressed, true):
            // "No, close it" — also a win.
            state.confirmPendingUntil = nil
            state.resistedToday += 1
            return .close

        @unknown default:
            return .close
        }
    }
}
