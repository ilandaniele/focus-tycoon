import Foundation
import FamilyControls
import ManagedSettings

@available(iOS 16.0, *)
enum AppBlockerShared {
    static let appGroup = "group.com.focustycoon.game"
    static let storeName = ManagedSettingsStore.Name("focus")

    private static var defaults: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }

    static var selection: FamilyActivitySelection {
        get {
            guard let data = defaults.data(forKey: "selection") else { return FamilyActivitySelection() }
            return (try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: data)) ?? FamilyActivitySelection()
        }
        set { defaults.set(try? PropertyListEncoder().encode(newValue), forKey: "selection") }
    }

    static var texts: [String: String] {
        get { defaults.dictionary(forKey: "texts") as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: "texts") }
    }

    static var usageTexts: [String: String] {
        get { defaults.dictionary(forKey: "usage_texts") as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: "usage_texts") }
    }

    static func applyShield() {
        let current = selection
        let store = ManagedSettingsStore(named: storeName)
        store.shield.applications = current.applicationTokens.isEmpty ? nil : current.applicationTokens
        store.shield.applicationCategories = current.categoryTokens.isEmpty ? nil : .specific(current.categoryTokens)
        store.shield.webDomains = current.webDomainTokens.isEmpty ? nil : current.webDomainTokens
    }

    static func clearShield() {
        ManagedSettingsStore(named: storeName).clearAllSettings()
    }
}
