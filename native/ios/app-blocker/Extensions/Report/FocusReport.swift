import DeviceActivity
import ManagedSettings
import SwiftUI

@main
struct FocusReportExtension: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TodayReport { TodayUsageView(rows: $0) }
    }
}

struct UsageRow: Identifiable {
    let id = UUID()
    let name: String
    let minutes: Int
}

struct TodayReport: DeviceActivityReportScene {
    let context = DeviceActivityReport.Context("today")
    let content: ([UsageRow]) -> TodayUsageView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> [UsageRow] {
        var minutesByApp: [String: Int] = [:]
        for await device in data {
            for await segment in device.activitySegments {
                for await category in segment.categories {
                    for await app in category.applications {
                        let name = app.application.localizedDisplayName ?? "?"
                        minutesByApp[name, default: 0] += Int(app.totalActivityDuration / 60)
                    }
                }
            }
        }
        return minutesByApp.filter { $0.value >= 1 }
            .sorted { $0.value > $1.value }
            .prefix(15)
            .map { UsageRow(name: $0.key, minutes: $0.value) }
    }
}

struct TodayUsageView: View {
    let rows: [UsageRow]

    var body: some View {
        let texts = AppBlockerShared.usageTexts
        if rows.isEmpty {
            Text(texts["empty"] ?? "")
                .font(.system(.body, design: .rounded))
                .foregroundStyle(Color(GameColors.ink))
                .padding()
        } else {
            List(rows) { row in
                Text(String(format: texts["line"] ?? "%@: %d", row.name, row.minutes))
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(Color(GameColors.ink))
                    .listRowBackground(Color(GameColors.cream))
            }
            .scrollContentBackground(.hidden)
            .background(Color(GameColors.sand))
        }
    }
}
