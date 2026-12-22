import Foundation
import UIKit
import SwiftUI
import FamilyControls
import DeviceActivity

@objc public class AppBlockerBridge: NSObject {
    private static let minimumInterval: TimeInterval = 15 * 60
    private static let maxSchedules = 20

    @objc public static func isSupported() -> Bool {
        if #available(iOS 16.0, *) { return true }
        return false
    }

    @objc public static func hasPermissions() -> Bool {
        guard #available(iOS 16.0, *) else { return false }
        return AuthorizationCenter.shared.authorizationStatus == .approved
    }

    @objc public static func requestPermissions(_ done: @escaping () -> Void) {
        guard #available(iOS 16.0, *) else { return }
        Task { @MainActor in
            do {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            } catch {
                NSLog("AppBlocker: authorization failed: \(error)")
            }
            done()
        }
    }

    @objc public static func selectedCount() -> Int {
        guard #available(iOS 16.0, *) else { return 0 }
        let selection = AppBlockerShared.selection
        return selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
    }

    @objc public static func pickApps(_ textsJson: String, done: @escaping (Int) -> Void) {
        guard #available(iOS 16.0, *) else { return }
        let texts = decode(textsJson)
        var controller: UIViewController?
        let view = AppPickerView(selection: AppBlockerShared.selection, texts: texts) { picked in
            if let picked { AppBlockerShared.selection = picked }
            controller?.dismiss(animated: true)
            done(selectedCount())
        }
        controller = UIHostingController(rootView: view)
        present(controller!)
    }

    @objc public static func startBlocking(_ windowsJson: String, textsJson: String) {
        guard #available(iOS 16.0, *) else { return }
        AppBlockerShared.texts = decode(textsJson)
        let now = Date()
        let windows = decodeWindows(windowsJson)
        let center = DeviceActivityCenter()
        center.stopMonitoring()
        AppBlockerShared.clearShield()
        for (index, window) in windows.prefix(maxSchedules).enumerated() {
            let isCurrent = window.start <= now && now < window.end
            if isCurrent { AppBlockerShared.applyShield() }
            if !isCurrent && window.end.timeIntervalSince(window.start) < minimumInterval { continue }
            let start = min(window.start, window.end.addingTimeInterval(-minimumInterval))
            let schedule = DeviceActivitySchedule(intervalStart: components(start), intervalEnd: components(window.end), repeats: false)
            do {
                try center.startMonitoring(DeviceActivityName("focus_\(index)"), during: schedule)
            } catch {
                NSLog("AppBlocker: could not schedule window \(index): \(error)")
            }
        }
    }

    @objc public static func stopBlocking() {
        guard #available(iOS 16.0, *) else { return }
        DeviceActivityCenter().stopMonitoring()
        AppBlockerShared.clearShield()
    }

    @objc public static func showUsageReport(_ textsJson: String) {
        guard #available(iOS 16.0, *) else { return }
        let texts = decode(textsJson)
        AppBlockerShared.usageTexts = texts
        var controller: UIViewController?
        let view = UsageReportView(texts: texts) { controller?.dismiss(animated: true) }
        controller = UIHostingController(rootView: view)
        present(controller!)
    }

    private static func present(_ controller: UIViewController) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        top?.present(controller, animated: true)
    }

    private static func decode(_ json: String) -> [String: String] {
        guard let data = json.data(using: .utf8) else { return [:] }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: String] ?? [:]
    }

    private static func decodeWindows(_ json: String) -> [(start: Date, end: Date)] {
        guard let data = json.data(using: .utf8),
              let pairs = (try? JSONSerialization.jsonObject(with: data)) as? [[Double]] else { return [] }
        return pairs.filter { $0.count == 2 }.map { (Date(timeIntervalSince1970: $0[0]), Date(timeIntervalSince1970: $0[1])) }
    }

    private static func components(_ date: Date) -> DateComponents {
        Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
    }
}
