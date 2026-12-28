import ManagedSettings
import ManagedSettingsUI
import UIKit

class FocusShield: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        make()
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        make()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        make()
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        make()
    }

    private func make() -> ShieldConfiguration {
        let texts = AppBlockerShared.texts
        let prefix = AppBlockerShared.isFocusing() ? "" : "limit_"
        let passKey = AppBlockerShared.isFocusing() ? "pass" : "limit_extend"
        let pass = AppBlockerShared.mode == .interrupt ? label(texts[passKey]) : nil
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialLight,
            backgroundColor: GameColors.cream,
            title: label(texts[prefix + "title"]),
            subtitle: label(texts[prefix + "body"]),
            primaryButtonLabel: label(texts["close"] ?? "OK"),
            primaryButtonBackgroundColor: GameColors.coral,
            secondaryButtonLabel: pass
        )
    }

    private func label(_ text: String?) -> ShieldConfiguration.Label {
        ShieldConfiguration.Label(text: text ?? "", color: GameColors.ink)
    }
}
