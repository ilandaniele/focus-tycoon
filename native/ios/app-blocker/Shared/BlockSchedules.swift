import DeviceActivity
import FamilyControls
import Foundation

@available(iOS 16.0, *)
enum BlockSchedules {
    static let remindPrefix = "remind_"
    static let limitPrefix = "limit_"

    private static let daily = DeviceActivityName("daily")
    private static let pass = DeviceActivityName("pass")
    private static let focusPrefix = "focus_"
    private static let minimumInterval: TimeInterval = 15 * 60
    private static let maxFocusSchedules = 18
    private static let passDuration: TimeInterval = 5 * 60
    private static let remindMinutes = [1, 5, 10, 15, 20, 25, 30, 40, 50, 60]
    private static let minutesPastLimit = [0, 5, 10, 15, 20, 30]

    static func startFocus() {
        stopFocus()
        let now = Date()
        for (index, window) in AppBlockerShared.windows.prefix(maxFocusSchedules).enumerated() {
            let isCurrent = window.start <= now && now < window.end
            if !isCurrent && window.end.timeIntervalSince(window.start) < minimumInterval { continue }
            let start = min(window.start, window.end.addingTimeInterval(-minimumInterval))
            let events = AppBlockerShared.mode == .notify ? usageEvents(remindPrefix, minutes: remindMinutes, countsPast: false) : [:]
            monitor(DeviceActivityName("\(focusPrefix)\(index)"), once(from: start, to: window.end), events)
        }
    }

    static func stopFocus() {
        let center = DeviceActivityCenter()
        center.stopMonitoring(center.activities.filter { $0.rawValue.hasPrefix(focusPrefix) })
    }

    static func setDailyLimit(_ minutes: Int) {
        let signature = limitSignature(minutes)
        if signature == AppBlockerShared.limitSignature { return }
        DeviceActivityCenter().stopMonitoring([daily])
        AppBlockerShared.limitReachedAt = nil
        guard minutes > 0 else {
            AppBlockerShared.limitSignature = signature
            return
        }
        let day = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0, second: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59, second: 59),
            repeats: true
        )
        let extra = AppBlockerShared.mode == .notify ? minutesPastLimit : [0]
        let started = monitor(daily, day, usageEvents(limitPrefix, minutes: extra.map { minutes + $0 }, countsPast: true))
        AppBlockerShared.limitSignature = started ? signature : nil
    }

    static func openForAWhile() {
        let end = Date().addingTimeInterval(passDuration)
        guard monitor(pass, once(from: end, to: end.addingTimeInterval(minimumInterval))) else { return }
        AppBlockerShared.passUntil = end
        AppBlockerShared.refreshShield()
    }

    private static func usageEvents(
        _ prefix: String, minutes: [Int], countsPast: Bool
    ) -> [DeviceActivityEvent.Name: DeviceActivityEvent] {
        let selection = AppBlockerShared.selection
        let pairs = minutes.map { (DeviceActivityEvent.Name("\(prefix)\($0)"), usageEvent(selection, $0, countsPast)) }
        return Dictionary(uniqueKeysWithValues: pairs)
    }

    private static func usageEvent(_ selection: FamilyActivitySelection, _ minutes: Int, _ countsPast: Bool) -> DeviceActivityEvent {
        let threshold = DateComponents(hour: minutes / 60, minute: minutes % 60)
        if #available(iOS 17.4, *) {
            return DeviceActivityEvent(
                applications: selection.applicationTokens, categories: selection.categoryTokens,
                webDomains: selection.webDomainTokens, threshold: threshold, includesPastActivity: countsPast
            )
        }
        return DeviceActivityEvent(
            applications: selection.applicationTokens, categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens, threshold: threshold
        )
    }

    @discardableResult
    private static func monitor(
        _ name: DeviceActivityName, _ schedule: DeviceActivitySchedule,
        _ events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
    ) -> Bool {
        do {
            try DeviceActivityCenter().startMonitoring(name, during: schedule, events: events)
            return true
        } catch {
            NSLog("AppBlocker: could not schedule \(name.rawValue): \(error)")
            return false
        }
    }

    private static func once(from start: Date, to end: Date) -> DeviceActivitySchedule {
        DeviceActivitySchedule(intervalStart: components(start), intervalEnd: components(end), repeats: false)
    }

    private static func components(_ date: Date) -> DateComponents {
        Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
    }

    private static func limitSignature(_ minutes: Int) -> Data {
        let selection = (try? JSONEncoder().encode(AppBlockerShared.selection)) ?? Data()
        return Data("\(minutes)|\(AppBlockerShared.mode == .notify)|".utf8) + selection
    }
}
