import SwiftUI

extension ContentView {
  var systemView: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        HStack(spacing: 12) {
          Label(systemStatus, systemImage: serviceIcon)
            .font(.title3)
            .foregroundStyle(isServiceRunning ? .green : .primary)
          Spacer()
          Button("Start") { Task { await startSystem() } }
            .disabled(isServiceRunning || isWorking)
          Button("Stop") { pendingAction = .stopSystem }
            .disabled(!isServiceRunning || isWorking)
          Button("Restart") { pendingAction = .restartSystem }
            .disabled(isWorking)
        }

        LazyVGrid(
          columns: [GridItem(.adaptive(minimum: 150), spacing: 12)],
          spacing: 12
        ) {
          overviewCard(
            "Running",
            value: "\(containers.filter(\.isRunning).count)",
            systemImage: "play.circle.fill",
            tint: .green
          )
          overviewCard(
            "Stopped",
            value: "\(containers.filter { !$0.isRunning }.count)",
            systemImage: "pause.circle",
            tint: .secondary
          )
          overviewCard(
            "Images",
            value: "\(images.count)",
            systemImage: "square.stack.3d.up",
            tint: .blue
          )
          overviewCard(
            "Volumes",
            value: "\(volumes.count)",
            systemImage: "externaldrive",
            tint: .orange
          )
          overviewCard(
            "Networks",
            value: "\(networks.count)",
            systemImage: "network",
            tint: .purple
          )
          overviewCard(
            "Registries",
            value: "\(registries.count)",
            systemImage: "key",
            tint: .yellow
          )
        }

        GroupBox("Status") {
          Text(
            systemDetails.isEmpty
              ? "No status output." : systemDetails
          )
          .font(.system(.body, design: .monospaced))
          .textSelection(.enabled)
          .frame(maxWidth: .infinity, alignment: .leading)
        }

        GroupBox("Last Command") {
          Text(
            lastCommandOutput.isEmpty
              ? "No commands run yet." : lastCommandOutput
          )
          .font(.system(.body, design: .monospaced))
          .textSelection(.enabled)
          .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
      .padding()
    }
    .navigationTitle("System")
  }

  private func overviewCard(
    _ title: String,
    value: String,
    systemImage: String,
    tint: Color
  ) -> some View {
    GroupBox {
      HStack(spacing: 12) {
        Image(systemName: systemImage)
          .font(.title3)
          .foregroundStyle(tint)
          .frame(width: 28)
        VStack(alignment: .leading, spacing: 2) {
          Text(value)
            .font(.title2.weight(.semibold))
          Text(title)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        Spacer(minLength: 0)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

#Preview("System") {
  ContentView(
    selection: .system,
    containers: ContentView.ContainerItem.preview,
    images: ContentView.ImageItem.preview,
    volumes: ContentView.ResourceItem.previewVolumes,
    networks: ContentView.ResourceItem.previewNetworks,
    registries: ContentView.ResourceItem.previewRegistries,
    systemStatus: "running",
    systemDetails: """
      status             running
      apiserver.version  0.12.3
      apiserver.commit   abc1234
      """,
    lastCommandOutput: "Pruned 2 network(s)."
  )
  .frame(width: 1100, height: 720)
}
