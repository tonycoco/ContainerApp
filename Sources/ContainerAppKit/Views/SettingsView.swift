import SwiftUI

extension ContentView {
  var settingsView: some View {
    Form {
      SwiftUI.Section("Refresh") {
        Toggle("Auto Refresh", isOn: $autoRefresh)
        Text("Lists refresh every 5 seconds while enabled.")
          .foregroundStyle(.secondary)
      }

      SwiftUI.Section("Backend") {
        LabeledContent("Primary", value: "container apiserver XPC")
        LabeledContent(
          "Service Lifecycle",
          value: "container CLI shell-out"
        )
        LabeledContent(
          "Pinned Package",
          value: "apple/container 0.12.3"
        )
      }
    }
    .formStyle(.grouped)
    .padding()
    .navigationTitle("Settings")
  }
}

#Preview("Settings") {
  ContentView(selection: .settings)
    .frame(width: 1100, height: 720)
}
