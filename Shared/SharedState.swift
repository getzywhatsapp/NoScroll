import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Settings and daily stats shared between the app and its extensions (via an App Group).
final class SharedState {
    static let shared = SharedState()

    static let appGroupID: String =
        Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String ?? "group.noscroll"

    private let defaults: UserDefaults

    private init() {
        defaults = UserDefaults(suiteName: SharedState.appGroupID) ?? .standard
    }

    private enum Key {
        static let selection = "selection"
        static let isEnabled = "isEnabled"
        static let unlockMinutes = "unlockMinutes"
        static let confirmPendingUntil = "confirmPendingUntil"
        static let unlockedUntil = "unlockedUntil"
        static let statsDay = "statsDay"
        static let unlocksToday = "unlocksToday"
        static let resistedToday = "resistedToday"
    }

    // MARK: Settings

    var selection: FamilyActivitySelection {
        get {
            guard let data = defaults.data(forKey: Key.selection),
                  let value = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
            else { return FamilyActivitySelection() }
            return value
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: Key.selection)
            }
        }
    }

    var isEnabled: Bool {
        get { defaults.object(forKey: Key.isEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.isEnabled) }
    }

    /// How many minutes of use one unlock gives you.
    var unlockMinutes: Int {
        get { let v = defaults.integer(forKey: Key.unlockMinutes); return v > 0 ? v : 5 }
        set { defaults.set(newValue, forKey: Key.unlockMinutes) }
    }

    // MARK: Shield flow

    /// Set after the first tap on the pause screen; the second tap (within 60s) unlocks.
    var confirmPendingUntil: Date? {
        get { defaults.object(forKey: Key.confirmPendingUntil) as? Date }
        set { defaults.set(newValue, forKey: Key.confirmPendingUntil) }
    }

    var isConfirmPending: Bool {
        guard let until = confirmPendingUntil else { return false }
        return until > Date()
    }

    /// When the current unlock window ends (nil = locked).
    var unlockedUntil: Date? {
        get { defaults.object(forKey: Key.unlockedUntil) as? Date }
        set { defaults.set(newValue, forKey: Key.unlockedUntil) }
    }

    // MARK: Daily stats (reset automatically each day)

    var unlocksToday: Int {
        get { resetStatsIfNewDay(); return defaults.integer(forKey: Key.unlocksToday) }
        set { resetStatsIfNewDay(); defaults.set(newValue, forKey: Key.unlocksToday) }
    }

    /// Times the user chose "close it" on the pause screen.
    var resistedToday: Int {
        get { resetStatsIfNewDay(); return defaults.integer(forKey: Key.resistedToday) }
        set { resetStatsIfNewDay(); defaults.set(newValue, forKey: Key.resistedToday) }
    }

    private func resetStatsIfNewDay() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())
        if defaults.string(forKey: Key.statsDay) != today {
            defaults.set(today, forKey: Key.statsDay)
            defaults.set(0, forKey: Key.unlocksToday)
            defaults.set(0, forKey: Key.resistedToday)
        }
    }
}

extension DeviceActivityName {
    static let unlockWindow = DeviceActivityName("unlockWindow")
}

extension DeviceActivityEvent.Name {
    static let usageLimit = DeviceActivityEvent.Name("usageLimit")
}

/// Turns the pause screen ("shield") on and off.
enum Shield {
    static let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("noscroll"))

    /// Lock all selected apps (or unlock everything if protection is off).
    static func apply() {
        let state = SharedState.shared
        state.unlockedUntil = nil
        guard state.isEnabled else {
            store.clearAllSettings()
            return
        }
        let selection = state.selection
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
    }

    /// Unlock for `minutes` of actual use. The system re-locks via the ActivityMonitor extension
    /// when that usage is reached, or when the window ends (Apple requires windows of >= 15 min).
    static func temporarilyUnlock(minutes: Int) throws {
        let state = SharedState.shared
        let selection = state.selection
        let center = DeviceActivityCenter()
        center.stopMonitoring([.unlockWindow])

        let now = Date()
        let windowSeconds = TimeInterval(max(15, minutes) * 60 + 30)
        let end = now.addingTimeInterval(windowSeconds)
        let calendar = Calendar.current
        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(parts, from: now),
            intervalEnd: calendar.dateComponents(parts, from: end),
            repeats: false
        )
        let event = DeviceActivityEvent(
            applications: selection.applicationTokens,
            categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens,
            threshold: DateComponents(minute: minutes)
        )
        try center.startMonitoring(.unlockWindow, during: schedule, events: [.usageLimit: event])

        store.clearAllSettings()
        state.unlockedUntil = end
    }
}
