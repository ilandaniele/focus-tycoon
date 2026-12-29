import Foundation
import UIKit
import SwiftUI
import FamilyControls

@objc public class AppBlockerBridge: NSObject {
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

    @objc public static func setMode(_ mode: String) {
        guard #available(iOS 16.0, *) else { return }
        AppBlockerShared.mode = BlockMode(rawValue: mode) ?? .interrupt
        AppBlockerShared.refreshShield()
    }

    @objc public static func startBlocking(_ windowsJson: String, textsJson: String) {
        guard #available(iOS 16.0, *) else { return }
        AppBlockerShared.texts = decode(textsJson)
        AppBlockerShared.windows = decodeWindows(windowsJson)
        BlockSchedules.startFocus()
        AppBlockerShared.refreshShield()
    }

    @objc public static func stopBlocking() {
        guard #available(iOS 16.0, *) else { return }
        AppBlockerShared.windows = []
        BlockSchedules.stopFocus()
        AppBlockerShared.refreshShield()
    }

    @objc public static func setDailyLimit(_ minutes: Int, textsJson: String) {
        guard #available(iOS 16.0, *) else { return }
        AppBlockerShared.texts = decode(textsJson)
        BlockSchedules.setDailyLimit(minutes)
        AppBlockerShared.refreshShield()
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

    private static func decodeWindows(_ json: String) -> [FocusWindow] {
        guard let data = json.data(using: .utf8),
              let pairs = (try? JSONSerialization.jsonObject(with: data)) as? [[Double]] else { return [] }
        return pairs.filter { $0.count == 2 }
            .map { FocusWindow(start: Date(timeIntervalSince1970: $0[0]), end: Date(timeIntervalSince1970: $0[1])) }
    }
}
