import Foundation
import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Draws the pause screen shown when a blocked app is opened.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        make(name: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        make(name: application.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        make(name: webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        make(name: webDomain.domain)
    }

    private func make(name: String?) -> ShieldConfiguration {
        let state = SharedState.shared
        let appName = name ?? "this app"
        let minutes = state.unlockMinutes

        if state.isConfirmPending {
            // Second step: make the cost visible before unlocking.
            let unlocks = state.unlocksToday
            let detail = unlocks == 0
                ? "This will be your first unlock today. You'll get \(minutes) minutes."
                : "You've already unlocked \(unlocks) time\(unlocks == 1 ? "" : "s") today. You'll get \(minutes) minutes."
            return ShieldConfiguration(
                backgroundBlurStyle: .systemUltraThinMaterialDark,
                backgroundColor: UIColor.black.withAlphaComponent(0.6),
                icon: UIImage(systemName: "hourglass"),
                title: .init(text: "Still want \(appName)?", color: .white),
                subtitle: .init(text: detail, color: .lightGray),
                primaryButtonLabel: .init(text: "Yes, \(minutes) minutes", color: .white),
                primaryButtonBackgroundColor: .systemGray,
                secondaryButtonLabel: .init(text: "No, close it", color: .white)
            )
        }

        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: UIColor.black.withAlphaComponent(0.6),
            icon: UIImage(systemName: "pause.circle.fill"),
            title: .init(text: "Pause.", color: .white),
            subtitle: .init(text: "Are you opening \(appName) on purpose, or out of habit?", color: .lightGray),
            primaryButtonLabel: .init(text: "Out of habit, close it", color: .black),
            primaryButtonBackgroundColor: .white,
            secondaryButtonLabel: .init(text: "I need it", color: .lightGray)
        )
    }
}
