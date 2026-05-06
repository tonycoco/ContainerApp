import ContainerAPIClient
import ContainerResource
import ContainerizationOCI
import Foundation

extension ContentView {
  func refreshAll(showSpinner: Bool = true) async {
    if showSpinner { isWorking = true }
    defer { if showSpinner { isWorking = false } }

    async let status: Void = refreshSystemStatus()
    async let containerList: Void = refreshContainers()
    async let imageList: Void = refreshImages()
    async let volumeList: Void = refreshVolumes()
    async let builderStatus: Void = refreshBuilder()
    async let dnsList: Void = refreshDNSDomains()
    async let networkList: Void = refreshNetworks()
    async let registryList: Void = refreshRegistries()
    _ = await (
      status, containerList, imageList, volumeList, builderStatus,
      dnsList, networkList, registryList
    )
    await refreshStats()
  }

  private func refreshSystemStatus() async {
    let status = await ContainerSystemService.details()
    systemStatus = status.state.statusTitle
    systemDetails = status.details
  }

  private func refreshContainers() async {
    do {
      let snapshots = try await ContainerClient().list(filters: .all)
      let data = try JSONEncoder().encode(snapshots)
      containers = try JSONDecoder().decode(
        [ContainerItem].self,
        from: data
      ).sorted {
        $0.id.localizedStandardCompare($1.id) == .orderedAscending
      }
    } catch {
      containers = []
      lastCommandOutput =
        "Could not load containers from apiserver: \(error)"
    }
  }

  private func refreshImages() async {
    do {
      let formatter = ByteCountFormatter()
      let clientImages = try await ClientImage.list()
      var loadedImages: [ImageItem] = []

      for image in clientImages {
        let size = try? await ClientImage.getFullImageSize(image: image)
        loadedImages.append(
          ImageItem(
            reference: image.reference,
            fullSize: size.map {
              formatter.string(fromByteCount: $0)
            },
            descriptor: ImageItem.Descriptor(
              digest: image.descriptor.digest,
              mediaType: image.descriptor.mediaType,
              size: Int(image.descriptor.size)
            )
          )
        )
      }

      images = loadedImages.sorted {
        $0.reference.localizedStandardCompare($1.reference)
          == .orderedAscending
      }
    } catch {
      images = []
      lastCommandOutput = "Could not load images from apiserver: \(error)"
    }
  }

  private func refreshVolumes() async {
    do {
      volumes = try await ClientVolume.list().map { volume in
        ResourceItem(
          id: volume.name,
          name: volume.name,
          status: volume.driver,
          detail: volume.format,
          description: volume.source
        )
      }
      .sorted {
        $0.name.localizedStandardCompare($1.name) == .orderedAscending
      }
    } catch {
      volumes = []
      lastCommandOutput = "Could not load volumes from apiserver: \(error)"
    }
  }

  private func refreshBuilder() async {
    builderItems = containers.filter { container in
      container.id == "buildkit" || container.id.hasPrefix("buildkit-")
        || container.image.localizedCaseInsensitiveContains("buildkit")
    }
    if selectedBuilderID == nil {
      selectedBuilderID = builderItems.first?.id
    }
  }

  private func refreshDNSDomains() async {
    let resolver = HostDNSResolver()
    dnsDomains = resolver.listDomains().map { domain in
      let name = domain.pqdn
      return ResourceItem(
        id: name,
        name: name,
        status: "configured",
        detail: "/etc/resolver",
        description: "container DNS resolver"
      )
    }
  }

  private func refreshNetworks() async {
    do {
      networks = try await NetworkClient().list().map { network in
        ResourceItem(
          id: network.id,
          name: network.id,
          status: network.state,
          detail: networkMode(network),
          description: networkDescription(network)
        )
      }
      .sorted {
        $0.name.localizedStandardCompare($1.name) == .orderedAscending
      }
    } catch {
      networks = []
      lastCommandOutput = "Could not load networks from apiserver: \(error)"
    }
  }

  private func refreshRegistries() async {
    do {
      registries = try KeychainHelper(
        securityDomain: Constants.keychainID
      ).list().map { registry in
        ResourceItem(
          id: registry.hostname,
          name: registry.hostname,
          status: "logged in",
          detail: registry.username,
          description: "modified \(registry.modifiedDate.formatted())"
        )
      }
      .sorted {
        $0.name.localizedStandardCompare($1.name) == .orderedAscending
      }
    } catch {
      registries = []
      lastCommandOutput = "Could not load registry credentials from keychain: \(error)"
    }
  }

  private func refreshStats() async {
    let runningIDs = containers.filter(\.isRunning).map(\.id)
    guard !runningIDs.isEmpty else {
      stats = []
      return
    }

    do {
      let client = ContainerClient()
      var firstSamples: [(String, ContainerResource.ContainerStats)] = []
      for id in runningIDs {
        if let sample = try? await client.stats(id: id) {
          firstSamples.append((id, sample))
        }
      }

      if !firstSamples.isEmpty {
        try await Task.sleep(for: .seconds(2))
      }

      var loadedStats: [StatItem] = []
      for (id, first) in firstSamples {
        let second = (try? await client.stats(id: id)) ?? first
        loadedStats.append(
          makeStatItem(id: id, first: first, second: second)
        )
      }
      stats = loadedStats
    } catch {
      stats = []
      lastCommandOutput = "Could not load stats from apiserver: \(error)"
    }
  }

  func loadLogs(showSpinner: Bool = true) async {
    guard let selectedLogContainerID else {
      logs = "Select a container..."
      return
    }

    if showSpinner { isWorking = true }
    defer { if showSpinner { isWorking = false } }

    do {
      let handles = try await ContainerClient().logs(
        id: selectedLogContainerID
      )
      let text = handles.compactMap { handle in
        _ = try? handle.seekToEnd()
        let endOffset = (try? handle.offset()) ?? 0
        let bytesToRead = min(
          UInt64(max(logLineCount * 512, 16 * 1024)),
          endOffset
        )
        try? handle.seek(toOffset: endOffset - bytesToRead)
        return String(
          data: handle.readDataToEndOfFile(),
          encoding: .utf8
        )
      }
      .joined(separator: "\n")

      logs =
        tailLines(text, count: logLineCount).isEmpty
        ? "No logs." : tailLines(text, count: logLineCount)
      lastCommandOutput =
        "Loaded logs for \(selectedLogContainerID) from apiserver."
    } catch {
      logs = "Could not load logs from apiserver: \(error)"
      lastCommandOutput = logs
    }
  }

  private func makeStatItem(
    id: String,
    first: ContainerResource.ContainerStats,
    second: ContainerResource.ContainerStats
  ) -> StatItem {
    let cpu: String
    if let firstCPU = first.cpuUsageUsec,
      let secondCPU = second.cpuUsageUsec
    {
      let delta = max(0, secondCPU - firstCPU)
      cpu = String(format: "%.2f%%", Double(delta) / 2_000_000.0 * 100.0)
    } else {
      cpu = "--"
    }

    let memoryUsage = second.memoryUsageBytes.map(formatBytes) ?? "--"
    let memoryLimit = second.memoryLimitBytes.map(formatBytes) ?? "--"
    let networkRx = second.networkRxBytes.map(formatBytes) ?? "--"
    let networkTx = second.networkTxBytes.map(formatBytes) ?? "--"
    let blockRead = second.blockReadBytes.map(formatBytes) ?? "--"
    let blockWrite = second.blockWriteBytes.map(formatBytes) ?? "--"
    let pids = second.numProcesses.map(String.init) ?? "--"

    return StatItem(
      id: id,
      cpu: cpu,
      memory: "\(memoryUsage) / \(memoryLimit)",
      network: "\(networkRx) / \(networkTx)",
      blockIO: "\(blockRead) / \(blockWrite)",
      pids: pids
    )
  }
}
