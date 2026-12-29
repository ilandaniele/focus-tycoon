import DeviceActivity
import Foundation
import UserNotifications

class FocusMonitor: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        AppBlockerShared.refreshShield()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        AppBlockerShared.refreshShield()
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        if event.rawValue.hasPrefix(BlockSchedules.limitPrefix) {
            AppBlockerShared.limitReachedAt = Date()
            AppBlockerShared.refreshShield()
        }
        guard AppBlockerShared.mode == .notify else { return }
        if AppBlockerShared.isFocusing() {
            notify("alert_title", "alert_body")
        } else if AppBlockerShared.isLimitReached() {
            notify("limit_title", "limit_body")
        }
    }

    private func notify(_ titleKey: String, _ bodyKey: String) {
        let texts = AppBlockerShared.texts
        let content = UNMutableNotificationContent()
        content.title = texts[titleKey] ?? ""
        content.body = texts[bodyKey] ?? ""
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "app_alert", content: content, trigger: nil))
    }
}
