import SwiftUI

extension ContentView {
  func resourceView<Actions: View>(
    title: String,
    emptyTitle: String,
    emptyDescription: String,
    items: [ResourceItem],
    selection: Binding<ResourceItem.ID?>,
    @ViewBuilder actions: () -> Actions
  ) -> some View {
    VStack(spacing: 0) {
      Table(filteredResources(items), selection: selection) {
        TableColumn("Name", value: \.name)
        TableColumn("Status", value: \.status)
        TableColumn("Detail", value: \.detail)
        TableColumn("Description", value: \.description)
      }
      .contextMenu(forSelectionType: ResourceItem.ID.self) { ids in
        resourceContextMenu(title: title, ids: ids)
      }
      .overlay {
        if filteredResources(items).isEmpty {
          ContentUnavailableView(
            items.isEmpty ? emptyTitle : "No Search Results",
            systemImage: "tray",
            description: Text(
              items.isEmpty
                ? emptyDescription
                : "No items match \"\(normalizedSearchText)\"."
            )
          )
        }
      }

      Divider()
      HStack {
        actions()
        Spacer()
      }
      .padding(12)
      .disabled(isWorking)
    }
    .navigationTitle(title)
  }

  @ViewBuilder
  private func resourceContextMenu(title: String, ids: Set<ResourceItem.ID>)
    -> some View
  {
    switch title {
    case "Volumes":
      if let id = ids.first {
        Button("Delete", role: .destructive) {
          pendingAction = .deleteVolume(id)
        }
      }
      Button("Prune", role: .destructive) {
        pendingAction = .pruneVolumes
      }
    case "DNS":
      if let id = ids.first {
        Button("Delete", role: .destructive) {
          pendingAction = .deleteDNS(id)
        }
      }
    case "Network":
      if let id = ids.first {
        Button("Delete", role: .destructive) {
          pendingAction = .deleteNetwork(id)
        }
      }
      Button("Prune", role: .destructive) {
        pendingAction = .pruneNetworks
      }
    case "Registry":
      if let id = ids.first {
        Button("Logout", role: .destructive) {
          pendingAction = .registryLogout(id)
        }
      }
    default:
      EmptyView()
    }
  }

  private func filteredResources(_ items: [ResourceItem]) -> [ResourceItem] {
    guard !normalizedSearchText.isEmpty else { return items }
    return items.filter { item in
      searchableText([
        item.name,
        item.status,
        item.detail,
        item.description,
      ])
      .localizedCaseInsensitiveContains(normalizedSearchText)
    }
  }
}
