import Foundation

extension ContentView {
  enum Section: String, CaseIterable, Identifiable {
    case containers = "Containers"
    case images = "Images"
    case volumes = "Volumes"
    case builder = "Builder"
    case dns = "DNS"
    case network = "Network"
    case registry = "Registry"
    case system = "System"
    case logs = "Logs"
    case settings = "Settings"

    var id: String { rawValue }

    var icon: String {
      switch self {
      case .containers: "shippingbox"
      case .images: "square.stack.3d.up"
      case .volumes: "externaldrive"
      case .builder: "hammer"
      case .dns: "network.badge.shield.half.filled"
      case .network: "network"
      case .registry: "key"
      case .logs: "doc.text"
      case .system: "switch.2"
      case .settings: "gearshape"
      }
    }
  }

  struct ContainerItem: Identifiable, Codable, Hashable {
    struct Configuration: Codable, Hashable {
      struct Platform: Codable, Hashable {
        var os: String?
        var architecture: String?
      }

      struct Image: Codable, Hashable {
        var reference: String?
      }

      struct Network: Codable, Hashable {
        var address: String?
        var ipv4Address: String?
        var gateway: String?
        var hostname: String?
        var network: String?
      }

      var id: String?
      var platform: Platform?
      var image: Image?
      var networks: [Network]?
    }

    var status: String?
    var configuration: Configuration?
    var networks: [Configuration.Network]?

    var id: String { configuration?.id ?? "unknown" }
    var image: String { configuration?.image?.reference ?? "-" }
    var os: String { configuration?.platform?.os ?? "-" }
    var architecture: String {
      configuration?.platform?.architecture ?? "-"
    }
    var state: String { status ?? "unknown" }
    var address: String {
      let address =
        networks?.compactMap { $0.address ?? $0.ipv4Address }.first
        ?? configuration?.networks?.compactMap {
          $0.address ?? $0.ipv4Address
        }.first
      return address ?? "-"
    }
    var isRunning: Bool {
      state.localizedCaseInsensitiveContains("running")
    }
  }

  struct ImageItem: Identifiable, Codable, Hashable {
    struct Descriptor: Codable, Hashable {
      var digest: String?
      var mediaType: String?
      var size: Int?
    }

    var reference: String
    var fullSize: String?
    var descriptor: Descriptor?

    var id: String { reference }
    var digest: String { descriptor?.digest ?? "-" }
    var size: String { fullSize ?? "-" }
  }

  struct StatItem: Identifiable, Hashable {
    var id: String
    var cpu: String
    var memory: String
    var network: String
    var blockIO: String
    var pids: String
  }

  struct ResourceItem: Identifiable, Hashable {
    var id: String
    var name: String
    var status: String
    var detail: String
    var description: String
  }

  enum PendingAction: Identifiable {
    case killContainer(String)
    case deleteContainer(String)
    case deleteImage(String)
    case cleanUpImageBlobs
    case deleteVolume(String)
    case pruneVolumes
    case deleteBuilder(String)
    case deleteDNS(String)
    case deleteNetwork(String)
    case pruneNetworks
    case registryLogout(String)
    case stopSystem
    case restartSystem

    var id: String {
      switch self {
      case .killContainer(let id): "kill-container-\(id)"
      case .deleteContainer(let id): "delete-container-\(id)"
      case .deleteImage(let reference): "delete-image-\(reference)"
      case .cleanUpImageBlobs: "cleanup-image-blobs"
      case .deleteVolume(let name): "delete-volume-\(name)"
      case .pruneVolumes: "prune-volumes"
      case .deleteBuilder(let id): "delete-builder-\(id)"
      case .deleteDNS(let domain): "delete-dns-\(domain)"
      case .deleteNetwork(let id): "delete-network-\(id)"
      case .pruneNetworks: "prune-networks"
      case .registryLogout(let host): "registry-logout-\(host)"
      case .stopSystem: "stop-system"
      case .restartSystem: "restart-system"
      }
    }

    var title: String {
      switch self {
      case .killContainer: "Kill Container?"
      case .deleteContainer: "Delete Container?"
      case .deleteImage: "Delete Image?"
      case .cleanUpImageBlobs: "Clean Up Image Blobs?"
      case .deleteVolume: "Delete Volume?"
      case .pruneVolumes: "Prune Volumes?"
      case .deleteBuilder: "Delete Builder?"
      case .deleteDNS: "Delete DNS Domain?"
      case .deleteNetwork: "Delete Network?"
      case .pruneNetworks: "Prune Networks?"
      case .registryLogout: "Log Out Registry?"
      case .stopSystem: "Stop Container Services?"
      case .restartSystem: "Restart Container Services?"
      }
    }

    var message: String {
      switch self {
      case .killContainer(let id): "This sends SIGTERM to \(id)."
      case .deleteContainer(let id): "This removes container \(id)."
      case .deleteImage(let reference): "This removes image \(reference)."
      case .cleanUpImageBlobs:
        "This removes orphaned image blobs that are not referenced by images."
      case .deleteVolume(let name):
        "This removes volume \(name). Data in the volume may be lost."
      case .pruneVolumes:
        "This removes volumes with no container references."
      case .deleteBuilder(let id):
        "This stops and removes builder \(id). It can be recreated later."
      case .deleteDNS(let domain):
        "This removes local DNS domain \(domain). Requires administrator authentication."
      case .deleteNetwork(let id):
        "This removes network \(id). Connected containers may be affected."
      case .pruneNetworks:
        "This removes networks with no container connections."
      case .registryLogout(let host):
        "This removes saved credentials for \(host)."
      case .stopSystem:
        "This stops all container services and running containers."
      case .restartSystem:
        "This stops and starts container services. Running containers may be interrupted."
      }
    }

    var confirmTitle: String {
      switch self {
      case .registryLogout: "Log Out"
      case .stopSystem: "Stop"
      case .restartSystem: "Restart"
      case .killContainer: "Kill"
      case .cleanUpImageBlobs: "Clean Up"
      case .pruneVolumes, .pruneNetworks: "Prune"
      default: "Delete"
      }
    }
  }
}
