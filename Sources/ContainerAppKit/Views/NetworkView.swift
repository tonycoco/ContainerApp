import ContainerResource
import SwiftUI

extension ContentView {
  var networkView: some View {
    resourceView(
      title: "Network",
      emptyTitle: "No Networks",
      emptyDescription:
        "Container networks will appear here when the service is running.",
      items: networks,
      selection: $selectedNetworkID,
      actions: {
        Button("Delete") {
          if let selectedNetworkID {
            pendingAction = .deleteNetwork(selectedNetworkID)
          }
        }
        .disabled(selectedNetworkID == nil)
        Button("Prune") { pendingAction = .pruneNetworks }
      }
    )
  }

  func networkDescription(_ network: NetworkState) -> String {
    switch network {
    case .created(let configuration):
      return [
        configuration.ipv4Subnet.map { String(describing: $0) },
        configuration.ipv6Subnet.map { String(describing: $0) },
      ]
      .compactMap { $0 }
      .joined(separator: " / ")
    case .running(_, let status):
      return [
        String(describing: status.ipv4Subnet),
        status.ipv6Subnet.map { String(describing: $0) },
      ]
      .compactMap { $0 }
      .joined(separator: " / ")
    }
  }

  func networkMode(_ network: NetworkState) -> String {
    switch network {
    case .created(let configuration), .running(let configuration, _):
      return String(describing: configuration.mode)
    }
  }
}

#Preview("Network") {
  ContentView(
    selection: .network,
    networks: ContentView.ResourceItem.previewNetworks
  )
  .frame(width: 1100, height: 720)
}
