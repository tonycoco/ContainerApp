import SwiftUI

extension ContentView {
  var builderView: some View {
    VStack(spacing: 0) {
      Table(filteredBuilderItems, selection: $selectedBuilderID) {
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
        TableColumn("CPU") { container in
          Text(container.configuration?.id == nil ? "-" : "-")
        }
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
          Button("Delete", role: .destructive) {
            pendingAction = .deleteBuilder(id)
          }
        }
      }
      .overlay {
        if filteredBuilderItems.isEmpty {
          ContentUnavailableView(
            builderItems.isEmpty
              ? "No Builder" : "No Search Results",
            systemImage: "hammer",
            description: Text(
              builderItems.isEmpty
                ? "The builder container has not been created yet."
                : "No builder items match \"\(normalizedSearchText)\"."
            )
          )
        }
      }

      Divider()
      HStack {
        Button("Start") {
          if let id = selectedBuilderID {
            Task { await runContainerCommand("start", id: id) }
          }
        }
        .disabled(selectedBuilder?.isRunning ?? true)
        Button("Stop") {
          if let id = selectedBuilderID {
            Task { await runContainerCommand("stop", id: id) }
          }
        }
        .disabled(!(selectedBuilder?.isRunning ?? false))
        Button("Delete") {
          if let id = selectedBuilderID {
            pendingAction = .deleteBuilder(id)
          }
        }
        .disabled(selectedBuilderID == nil)
        Spacer()
      }
      .padding(12)
      .disabled(isWorking)
    }
    .navigationTitle("Builder")
  }

  private var selectedBuilder: ContainerItem? {
    guard let selectedBuilderID else { return nil }
    return builderItems.first { $0.id == selectedBuilderID }
  }

  private var filteredBuilderItems: [ContainerItem] {
    guard !normalizedSearchText.isEmpty else { return builderItems }
    return builderItems.filter { container in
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
}

#Preview("Builder") {
  ContentView(
    selection: .builder,
    builderItems: [ContentView.ContainerItem.preview[2]]
  )
  .frame(width: 1100, height: 720)
}
