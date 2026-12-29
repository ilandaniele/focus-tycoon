import SwiftUI
import FamilyControls

@available(iOS 16.0, *)
struct AppPickerView: View {
    @State var selection: FamilyActivitySelection
    let texts: [String: String]
    let onFinish: (FamilyActivitySelection?) -> Void

    var body: some View {
        NavigationStack {
            FamilyActivityPicker(selection: $selection)
                .navigationTitle(texts["title"] ?? "")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Color(GameColors.cream), for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(texts["cancel"] ?? "") { onFinish(nil) }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(texts["done"] ?? "") { onFinish(selection) }
                    }
                }
        }
        .tint(Color(GameColors.coral))
        .preferredColorScheme(.light)
    }
}
