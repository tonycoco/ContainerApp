import Foundation
import SwiftUI

public struct ContentView: View {
  @SwiftUI.State var selection: Section? = .containers
  @SwiftUI.State var containers: [ContainerItem] = []
  @SwiftUI.State var images: [ImageItem] = []
  @SwiftUI.State var volumes: [ResourceItem] = []
  @SwiftUI.State var builderItems: [ContainerItem] = []
  @SwiftUI.State var dnsDomains: [ResourceItem] = []
  @SwiftUI.State var networks: [ResourceItem] = []
  @SwiftUI.State var registries: [ResourceItem] = []
  @SwiftUI.State var stats: [StatItem] = []
  @SwiftUI.State var selectedContainerID: ContainerItem.ID?
  @SwiftUI.State var selectedImageID: ImageItem.ID?
  @SwiftUI.State var selectedVolumeID: ResourceItem.ID?
  @SwiftUI.State var selectedDNSID: ResourceItem.ID?
  @SwiftUI.State var selectedNetworkID: ResourceItem.ID?
  @SwiftUI.State var selectedRegistryID: ResourceItem.ID?
  @SwiftUI.State var selectedBuilderID: ContainerItem.ID?
  @SwiftUI.State var selectedLogContainerID: ContainerItem.ID?
  @SwiftUI.State var logs = "Select a container..."
  @SwiftUI.State var logsCleared = false
  @SwiftUI.State var systemStatus = "Checking..."
  @SwiftUI.State var systemDetails = ""
  @SwiftUI.State var lastCommandOutput = ""
  @SwiftUI.State var searchText = ""
  @SwiftUI.State var pendingAction: PendingAction?
  @SwiftUI.State var isWorking = false
  @SwiftUI.State var autoRefresh = true
  @SwiftUI.State var logLineCount = 200

  public init() {
    self.init(selection: .containers)
  }

  init(
    selection: Section? = .containers,
    containers: [ContainerItem] = [],
    images: [ImageItem] = [],
    volumes: [ResourceItem] = [],
    builderItems: [ContainerItem] = [],
    dnsDomains: [ResourceItem] = [],
    networks: [ResourceItem] = [],
    registries: [ResourceItem] = [],
    stats: [StatItem] = [],
    logs: String = "Select a container...",
    systemStatus: String = "Checking...",
    systemDetails: String = "",
    lastCommandOutput: String = ""
  ) {
    self._selection = SwiftUI.State(initialValue: selection)
    self._containers = SwiftUI.State(initialValue: containers)
    self._images = SwiftUI.State(initialValue: images)
    self._volumes = SwiftUI.State(initialValue: volumes)
    self._builderItems = SwiftUI.State(initialValue: builderItems)
    self._dnsDomains = SwiftUI.State(initialValue: dnsDomains)
    self._networks = SwiftUI.State(initialValue: networks)
    self._registries = SwiftUI.State(initialValue: registries)
    self._stats = SwiftUI.State(initialValue: stats)
    self._logs = SwiftUI.State(initialValue: logs)
    self._systemStatus = SwiftUI.State(initialValue: systemStatus)
    self._systemDetails = SwiftUI.State(initialValue: systemDetails)
    self._lastCommandOutput = SwiftUI.State(initialValue: lastCommandOutput)
  }

  private var logTailKey: String {
    guard selection == .logs, let selectedLogContainerID else {
      return "inactive"
    }
    return "\(selectedLogContainerID)-\(logLineCount)"
  }

  private var isXcodePreview: Bool {
    ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
  }

  public var body: some View {
    NavigationSplitView {
      List(Section.allCases, selection: $selection) { section in
        NavigationLink(value: section) {
          Label(section.rawValue, systemImage: section.icon)
        }
      }
      .navigationTitle("Container")
      .safeAreaInset(edge: .bottom) {
        VStack(alignment: .leading, spacing: 8) {
          Toggle("Auto Refresh", isOn: $autoRefresh)
            .font(.caption)
          Label(systemStatus.capitalized, systemImage: serviceIcon)
            .font(.caption)
            .foregroundStyle(isServiceRunning ? .green : .secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
      }
    } detail: {
      switch selection ?? .containers {
      case .containers:
        containersView
      case .images:
        imagesView
      case .volumes:
        volumesView
      case .builder:
        builderView
      case .dns:
        dnsView
      case .network:
        networkView
      case .registry:
        registryView
      case .system:
        systemView
      case .logs:
        logsView
      case .settings:
        settingsView
      }
    }
    .toolbar {
      ToolbarItemGroup {
        Button {
          Task { await refreshAll() }
        } label: {
          Label("Refresh", systemImage: "arrow.clockwise")
        }
        .disabled(isWorking)

        if isWorking {
          ProgressView()
            .controlSize(.small)
        }
      }
    }
    .task {
      guard !isXcodePreview else { return }
      await refreshAll()
    }
    .searchable(text: $searchText, placement: .toolbar, prompt: "Search")
    .task(id: autoRefresh) {
      guard autoRefresh, !isXcodePreview else { return }
      while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(5))
        await refreshAll(showSpinner: false)
      }
    }
    .task(id: logTailKey) {
      guard !isXcodePreview, selection == .logs, selectedLogContainerID != nil else {
        return
      }
      if !logsCleared { await loadLogs(showSpinner: false) }
      while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(2))
        if !logsCleared { await loadLogs(showSpinner: false) }
      }
    }
    .confirmationDialog(
      pendingAction?.title ?? "Confirm Action",
      isPresented: Binding(
        get: { pendingAction != nil },
        set: { if !$0 { pendingAction = nil } }
      ),
      titleVisibility: .visible,
      presenting: pendingAction
    ) { action in
      Button(action.confirmTitle, role: .destructive) {
        Task { await performPendingAction(action) }
      }
      Button("Cancel", role: .cancel) {
        pendingAction = nil
      }
    } message: { action in
      Text(action.message)
    }
  }

  var isServiceRunning: Bool {
    systemStatus.localizedCaseInsensitiveContains("running")
  }

  var serviceIcon: String {
    isServiceRunning ? "checkmark.circle.fill" : "exclamationmark.circle"
  }

  var normalizedSearchText: String {
    searchText.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  func searchableText(_ parts: [String]) -> String {
    parts.joined(separator: " ")
  }
}

#Preview("Default") {
  ContentView(
    selection: .containers,
    containers: ContentView.ContainerItem.preview,
    images: ContentView.ImageItem.preview,
    volumes: ContentView.ResourceItem.previewVolumes,
    builderItems: [ContentView.ContainerItem.preview[2]],
    dnsDomains: ContentView.ResourceItem.previewDNS,
    networks: ContentView.ResourceItem.previewNetworks,
    registries: ContentView.ResourceItem.previewRegistries,
    stats: ContentView.StatItem.preview,
    systemStatus: "running",
    systemDetails: "status   running\napiserver.version  0.12.3"
  )
  .frame(width: 1100, height: 720)
}
