import SwiftUI

extension ContentView {
  var dnsView: some View {
    resourceView(
      title: "DNS",
      emptyTitle: "No DNS Domains",
      emptyDescription:
        "Container DNS resolver domains will appear here if configured.",
      items: dnsDomains,
      selection: $selectedDNSID,
      actions: {
        Button("Delete") {
          if let selectedDNSID {
            pendingAction = .deleteDNS(selectedDNSID)
          }
        }
        .disabled(selectedDNSID == nil)
      }
    )
  }
}

#Preview("DNS") {
  ContentView(
    selection: .dns,
    dnsDomains: ContentView.ResourceItem.previewDNS
  )
  .frame(width: 1100, height: 720)
}
