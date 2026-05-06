import SwiftUI

extension ContentView {
  var registryView: some View {
    resourceView(
      title: "Registry",
      emptyTitle: "No Registry Logins",
      emptyDescription:
        "Registry logins will appear here after container registry login.",
      items: registries,
      selection: $selectedRegistryID,
      actions: {
        Button("Logout") {
          if let selectedRegistryID {
            pendingAction = .registryLogout(selectedRegistryID)
          }
        }
        .disabled(selectedRegistryID == nil)
      }
    )
  }
}

#Preview("Registry") {
  ContentView(
    selection: .registry,
    registries: ContentView.ResourceItem.previewRegistries
  )
  .frame(width: 1100, height: 720)
}
