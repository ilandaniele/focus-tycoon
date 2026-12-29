import Foundation
import DeviceActivity
import FamilyControls
import ManagedSettings

enum BlockMode: String {
    case notify, interrupt, strict
}

struct FocusWindow: Codable {
    let start: Date
    let end: Date
}

@available(iOS 16.0, *)
enum AppBlockerShared {
    static let appGroup = "group.com.focustycoon.game"
    static let storeName = ManagedSettingsStore.Name("focus")
    private static let callbackTolerance: TimeInterval = 5

    private static var defaults: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }

    static var selection: FamilyActivitySelection {
        get { read("selection") ?? FamilyActivitySelection() }
        set { write(newValue, "selection") }
    }

    static var windows: [FocusWindow] {
        get { read("windows") ?? [] }
        set { write(newValue, "windows") }
    }

    static var mode: BlockMode {
        get { BlockMode(rawValue: defaults.string(forKey: "mode") ?? "") ?? .interrupt }
        set { defaults.set(newValue.rawValue, forKey: "mode") }
    }

    static var passUntil: Date {
        get { read("pass_until") ?? .distantPast }
        set { write(newValue, "pass_until") }
    }

    static var limitReachedAt: Date? {
        get { read("limit_reached_at") }
        set { write(newValue, "limit_reached_at") }
    }

    static var limitSignature: Data? {
        get { defaults.data(forKey: "limit_signature") }
        set { defaults.set(newValue, forKey: "limit_signature") }
    }

    static var texts: [String: String] {
        get { defaults.dictionary(forKey: "texts") as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: "texts") }
    }

    static var usageTexts: [String: String] {
        get { defaults.dictionary(forKey: "usage_texts") as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: "usage_texts") }
    }

    static func isFocusing(at now: Date = Date()) -> Bool {
        windows.contains { $0.start <= now + callbackTolerance && now + callbackTolerance < $0.end }
    }

    static func isLimitReached() -> Bool {
        limitReachedAt.map(Calendar.current.isDateInToday) ?? false
    }

    static func refreshShield() {
        let now = Date()
        let onPass = mode == .interrupt && now + callbackTolerance < passUntil
        if mode != .notify && !onPass && (isFocusing(at: now) || isLimitReached()) {
            applyShield()
        } else {
            ManagedSettingsStore(named: storeName).clearAllSettings()
        }
    }

    private static func applyShield() {
        let current = selection
        let store = ManagedSettingsStore(named: storeName)
        store.shield.applications = current.applicationTokens.isEmpty ? nil : current.applicationTokens
        store.shield.applicationCategories = current.categoryTokens.isEmpty ? nil : .specific(current.categoryTokens)
        store.shield.webDomains = current.webDomainTokens.isEmpty ? nil : current.webDomainTokens
    }

    private static func read<Value: Decodable>(_ key: String) -> Value? {
        defaults.data(forKey: key).flatMap { try? PropertyListDecoder().decode([Value].self, from: $0).first }
    }

    private static func write<Value: Encodable>(_ value: Value?, _ key: String) {
        defaults.set(value.flatMap { try? PropertyListEncoder().encode([$0]) }, forKey: key)
    }
}
