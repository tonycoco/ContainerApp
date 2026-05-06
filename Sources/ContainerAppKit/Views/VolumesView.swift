import SwiftUI

extension ContentView {
  var volumesView: some View {
    resourceView(
      title: "Volumes",
      emptyTitle: "No Volumes",
      emptyDescription:
        "Create volumes by attaching them when creating containers.",
      items: volumes,
      selection: $selectedVolumeID,
      actions: {
        Button("Delete") {
          if let selectedVolumeID {
            pendingAction = .deleteVolume(selectedVolumeID)
          }
        }
        .disabled(selectedVolumeID == nil)
        Button("Prune") { pendingAction = .pruneVolumes }
      }
    )
  }
}

#Preview("Volumes") {
  ContentView(
    selection: .volumes,
    volumes: ContentView.ResourceItem.previewVolumes
  )
  .frame(width: 1100, height: 720)
}
