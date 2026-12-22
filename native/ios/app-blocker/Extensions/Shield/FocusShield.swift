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
        let ink = UIColor(red: 0.18, green: 0.23, blue: 0.18, alpha: 1)
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialLight,
            backgroundColor: UIColor(red: 0.96, green: 0.93, blue: 0.88, alpha: 1),
            title: ShieldConfiguration.Label(text: texts["title"] ?? "", color: ink),
            subtitle: ShieldConfiguration.Label(text: texts["body"] ?? "", color: ink),
            primaryButtonLabel: ShieldConfiguration.Label(text: texts["close"] ?? "OK", color: .white),
            primaryButtonBackgroundColor: UIColor(red: 0.31, green: 0.54, blue: 0.36, alpha: 1)
        )
    }
}
