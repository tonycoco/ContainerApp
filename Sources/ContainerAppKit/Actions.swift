import ContainerAPIClient
import ContainerizationOCI
import Foundation

extension ContentView {
  func runSelectedContainerCommand(_ command: String) {
    guard let selectedContainerID else { return }
    Task { await runContainerCommand(command, id: selectedContainerID) }
  }

  func performPendingAction(_ action: PendingAction) async {
    pendingAction = nil

    switch action {
    case .killContainer(let id):
      await runContainerCommand("kill", id: id)
    case .deleteContainer(let id):
      await runContainerCommand("delete", id: id)
    case .deleteImage(let reference):
      await runImageCommand("delete", reference: reference)
    case .cleanUpImageBlobs:
      await cleanUpImageBlobs()
    case .deleteVolume(let name):
      await deleteVolume(name)
    case .pruneVolumes:
      await pruneVolumes()
    case .deleteBuilder(let id):
      await deleteBuilder(id)
    case .deleteDNS(let domain):
      await deleteDNSDomain(domain)
    case .deleteNetwork(let id):
      await deleteNetwork(id)
    case .pruneNetworks:
      await pruneNetworks()
    case .registryLogout(let host):
      await logoutRegistry(host)
    case .stopSystem:
      await stopSystem()
    case .restartSystem:
      await restartSystem()
    }
  }

  func runContainerCommand(_ command: String, id: String) async {
    isWorking = true
    defer { isWorking = false }

    let client = ContainerClient()
    do {
      switch command {
      case "start":
        let container = try await client.get(id: id)
        if container.status != .running {
          let process = try await client.bootstrap(
            id: id,
            stdio: [nil, nil, nil]
          )
          try await process.start()
        }
        lastCommandOutput = "Started container \(id)."
      case "stop":
        try await client.stop(id: id)
        lastCommandOutput = "Stopped container \(id)."
      case "kill":
        try await client.kill(id: id, signal: SIGTERM)
        lastCommandOutput = "Killed container \(id)."
      case "delete":
        try await client.delete(id: id)
        lastCommandOutput = "Deleted container \(id)."
      default:
        lastCommandOutput = "Unsupported container command: \(command)"
      }
    } catch {
      lastCommandOutput = "Container command failed: \(error)"
    }

    await refreshAll()
  }

  private func runImageCommand(_ command: String, reference: String) async {
    isWorking = true
    defer { isWorking = false }

    do {
      switch command {
      case "delete":
        try await ClientImage.delete(reference: reference)
        lastCommandOutput = "Deleted image \(reference)."
      default:
        lastCommandOutput = "Unsupported image command: \(command)"
      }
    } catch {
      lastCommandOutput = "Image command failed: \(error)"
    }

    await refreshAll()
  }

  func pullImage(_ reference: String) async {
    isWorking = true
    defer { isWorking = false }

    do {
      _ = try await ClientImage.pull(reference: reference)
      lastCommandOutput = "Pulled image \(reference)."
    } catch {
      lastCommandOutput = "Image pull failed: \(error)"
    }

    await refreshAll()
  }

  private func cleanUpImageBlobs() async {
    isWorking = true
    defer { isWorking = false }

    do {
      let (digests, size) = try await ClientImage.cleanUpOrphanedBlobs()
      lastCommandOutput =
        "Cleaned up \(digests.count) orphaned blobs, reclaiming \(formatBytes(size))."
    } catch {
      lastCommandOutput = "Image cleanup failed: \(error)"
    }

    await refreshAll()
  }

  private func deleteVolume(_ name: String) async {
    isWorking = true
    defer { isWorking = false }

    do {
      try await ClientVolume.delete(name: name)
      lastCommandOutput = "Deleted volume \(name)."
    } catch {
      lastCommandOutput = "Volume delete failed: \(error)"
    }

    await refreshAll()
  }

  private func pruneVolumes() async {
    isWorking = true
    defer { isWorking = false }

    do {
      let allVolumes = try await ClientVolume.list()
      let containers = try await ContainerClient().list()
      var volumesInUse = Set<String>()

      for container in containers {
        for mount in container.configuration.mounts {
          if mount.isVolume, let volumeName = mount.volumeName {
            volumesInUse.insert(volumeName)
          }
        }
      }

      let volumesToPrune = allVolumes.filter {
        !volumesInUse.contains($0.name)
      }
      var prunedVolumes: [String] = []
      var reclaimedBytes: UInt64 = 0
      var failures: [String] = []

      for volume in volumesToPrune {
        do {
          reclaimedBytes += (try? await ClientVolume.volumeDiskUsage(name: volume.name)) ?? 0
          try await ClientVolume.delete(name: volume.name)
          prunedVolumes.append(volume.name)
        } catch {
          failures.append("\(volume.name): \(error)")
        }
      }

      let summary =
        "Pruned \(prunedVolumes.count) volume(s), reclaiming \(formatBytes(reclaimedBytes))."
      lastCommandOutput =
        failures.isEmpty
        ? summary
        : "\(summary) Failed: \(failures.joined(separator: "; "))"
    } catch {
      lastCommandOutput = "Volume prune failed: \(error)"
    }

    await refreshAll()
  }

  private func deleteBuilder(_ id: String) async {
    isWorking = true
    defer { isWorking = false }

    let client = ContainerClient()
    do {
      let container = try? await client.get(id: id)
      if container?.status == .running {
        try await client.stop(id: id)
      }
      try await client.delete(id: id)
      lastCommandOutput = "Deleted builder \(id)."
    } catch {
      lastCommandOutput = "Builder delete failed: \(error)"
    }

    await refreshAll()
  }

  private func deleteNetwork(_ id: String) async {
    isWorking = true
    defer { isWorking = false }

    do {
      try await NetworkClient().delete(id: id)
      lastCommandOutput = "Deleted network \(id)."
    } catch {
      lastCommandOutput = "Network delete failed: \(error)"
    }

    await refreshAll()
  }

  private func pruneNetworks() async {
    isWorking = true
    defer { isWorking = false }

    do {
      let networkClient = NetworkClient()
      let allNetworks = try await networkClient.list()
      let allContainers = try await ContainerClient().list()

      var networksInUse = Set<String>()
      for container in allContainers {
        for attachment in container.configuration.networks {
          networksInUse.insert(attachment.network)
        }
      }

      let networksToPrune = allNetworks.filter { network in
        !network.isBuiltin && !networksInUse.contains(network.id)
      }

      var prunedNetworks: [String] = []
      var failures: [String] = []

      for network in networksToPrune {
        do {
          try await networkClient.delete(id: network.id)
          prunedNetworks.append(network.id)
        } catch {
          failures.append("\(network.id): \(error)")
        }
      }

      let summary = "Pruned \(prunedNetworks.count) network(s)."
      lastCommandOutput =
        failures.isEmpty
        ? summary
        : "\(summary) Failed: \(failures.joined(separator: "; "))"
    } catch {
      lastCommandOutput = "Network prune failed: \(error)"
    }

    await refreshAll()
  }

  private func logoutRegistry(_ host: String) async {
    isWorking = true
    defer { isWorking = false }

    do {
      try KeychainHelper(securityDomain: Constants.keychainID).delete(
        hostname: host
      )
      lastCommandOutput = "Logged out of \(host)."
    } catch {
      lastCommandOutput = "Registry logout failed: \(error)"
    }

    await refreshAll()
  }
}
