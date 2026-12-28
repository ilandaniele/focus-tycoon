import SwiftUI
import DeviceActivity

@available(iOS 16.0, *)
struct UsageReportView: View {
    let texts: [String: String]
    let onClose: () -> Void

    private var filter: DeviceActivityFilter {
        let today = Calendar.current.dateInterval(of: .day, for: Date()) ?? DateInterval(start: Date(), duration: 0)
        return DeviceActivityFilter(segment: .daily(during: today))
    }

    var body: some View {
        NavigationStack {
            DeviceActivityReport(DeviceActivityReport.Context("today"), filter: filter)
                .navigationTitle(texts["title"] ?? "")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Color(GameColors.cream), for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(texts["close"] ?? "") { onClose() }
                    }
                }
        }
        .tint(Color(GameColors.coral))
        .preferredColorScheme(.light)
    }
}
