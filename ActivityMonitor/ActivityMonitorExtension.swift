import Foundation
import DeviceActivity
import ManagedSettings

/// Runs in the background and re-locks the apps when an unlock runs out.
class ActivityMonitorExtension: DeviceActivityMonitor {
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        Shield.apply()
        DeviceActivityCenter().stopMonitoring([activity])
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        Shield.apply()
    }
}
