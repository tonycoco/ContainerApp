import SwiftUI

extension ContentView {
  var containersView: some View {
    VStack(spacing: 0) {
      Table(filteredContainers, selection: $selectedContainerID) {
        TableColumn("Name") { container in
          HStack {
            Circle()
              .fill(container.isRunning ? .green : .secondary)
              .frame(width: 8, height: 8)
            Text(container.id)
              .fontWeight(.medium)
          }
        }
        TableColumn("Image", value: \.image)
        TableColumn("State", value: \.state)
        TableColumn("OS", value: \.os)
        TableColumn("Arch", value: \.architecture)
        TableColumn("Address", value: \.address)
      }
      .contextMenu(forSelectionType: ContainerItem.ID.self) { ids in
        if let id = ids.first {
          Button("Start") {
            Task { await runContainerCommand("start", id: id) }
          }
          .disabled(containerIsRunning(id))
          Button("Stop") {
            Task { await runContainerCommand("stop", id: id) }
          }
          .disabled(!containerIsRunning(id))
          Divider()
          Button("Show Logs") {
            selectedLogContainerID = id
            selection = .logs
          }
          Divider()
          Button("Kill", role: .destructive) {
            pendingAction = .killContainer(id)
          }
          .disabled(!containerIsRunning(id))
          Button("Delete", role: .destructive) {
            pendingAction = .deleteContainer(id)
          }
        }
      }
      .overlay {
        if filteredContainers.isEmpty {
          ContentUnavailableView(
            containers.isEmpty
              ? "No Containers" : "No Search Results",
            systemImage: "shippingbox",
            description: Text(
              containers.isEmpty
                ? "Start the container service or create a container."
                : "No containers match \"\(normalizedSearchText)\"."
            )
          )
        }
      }

      Divider()
      containerActions
      statsPanel
    }
    .navigationTitle("Containers")
  }

  private var containerActions: some View {
    HStack {
      Button("Start") { runSelectedContainerCommand("start") }
        .disabled(selectedContainer?.isRunning ?? true)
      Button("Stop") { runSelectedContainerCommand("stop") }
        .disabled(!(selectedContainer?.isRunning ?? false))
      Button("Kill") {
        if let selectedContainerID {
          pendingAction = .killContainer(selectedContainerID)
        }
      }
      .disabled(!(selectedContainer?.isRunning ?? false))
      Button("Delete") {
        if let selectedContainerID {
          pendingAction = .deleteContainer(selectedContainerID)
        }
      }
      Button("Logs") {
        selectedLogContainerID = selectedContainerID
        selection = .logs
        Task { await loadLogs(showSpinner: false) }
      }
      Spacer()
    }
    .padding(12)
    .disabled(selectedContainerID == nil || isWorking)
  }

  private var statsPanel: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("Stats")
        .font(.headline)
      Table(stats) {
        TableColumn("Container", value: \.id)
        TableColumn("CPU", value: \.cpu)
        TableColumn("Memory", value: \.memory)
        TableColumn("Network", value: \.network)
        TableColumn("Block I/O", value: \.blockIO)
        TableColumn("PIDs", value: \.pids)
      }
      .frame(height: 150)
    }
    .padding([.horizontal, .bottom], 12)
  }

  var filteredContainers: [ContainerItem] {
    guard !normalizedSearchText.isEmpty else { return containers }
    return containers.filter { container in
      searchableText([
        container.id,
        container.image,
        container.state,
        container.os,
        container.architecture,
        container.address,
      ])
      .localizedCaseInsensitiveContains(normalizedSearchText)
    }
  }

  var selectedContainer: ContainerItem? {
    guard let selectedContainerID else { return nil }
    return containers.first { $0.id == selectedContainerID }
  }

  func containerIsRunning(_ id: ContainerItem.ID) -> Bool {
    containers.first { $0.id == id }?.isRunning ?? false
  }
}

#Preview("Containers") {
  ContentView(
    selection: .containers,
    containers: ContentView.ContainerItem.preview,
    stats: ContentView.StatItem.preview
  )
  .frame(width: 1100, height: 720)
}
