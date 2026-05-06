import Foundation

extension ContentView.ContainerItem {
  static let preview: [ContentView.ContainerItem] = [
    ContentView.ContainerItem(
      status: "running",
      configuration: ContentView.ContainerItem.Configuration(
        id: "nginx-1",
        platform: ContentView.ContainerItem.Configuration.Platform(
          os: "linux",
          architecture: "arm64"
        ),
        image: ContentView.ContainerItem.Configuration.Image(
          reference: "docker.io/library/nginx:alpine"
        ),
        networks: nil
      ),
      networks: [
        ContentView.ContainerItem.Configuration.Network(
          address: "192.168.64.10",
          ipv4Address: "192.168.64.10",
          gateway: "192.168.64.1",
          hostname: "nginx-1",
          network: "default"
        )
      ]
    ),
    ContentView.ContainerItem(
      status: "stopped",
      configuration: ContentView.ContainerItem.Configuration(
        id: "redis-1",
        platform: ContentView.ContainerItem.Configuration.Platform(
          os: "linux",
          architecture: "arm64"
        ),
        image: ContentView.ContainerItem.Configuration.Image(
          reference: "docker.io/library/redis:7"
        ),
        networks: nil
      ),
      networks: nil
    ),
    ContentView.ContainerItem(
      status: "running",
      configuration: ContentView.ContainerItem.Configuration(
        id: "buildkit",
        platform: ContentView.ContainerItem.Configuration.Platform(
          os: "linux",
          architecture: "arm64"
        ),
        image: ContentView.ContainerItem.Configuration.Image(
          reference: "ghcr.io/apple/container-builder-shim/builder:latest"
        ),
        networks: nil
      ),
      networks: [
        ContentView.ContainerItem.Configuration.Network(
          address: "192.168.64.20",
          ipv4Address: "192.168.64.20",
          gateway: "192.168.64.1",
          hostname: "buildkit",
          network: "default"
        )
      ]
    ),
  ]
}

extension ContentView.ImageItem {
  static let preview: [ContentView.ImageItem] = [
    ContentView.ImageItem(
      reference: "docker.io/library/nginx:alpine",
      fullSize: "12.5 MB",
      descriptor: ContentView.ImageItem.Descriptor(
        digest: "sha256:abc123def4567890123456789abcdef0",
        mediaType: "application/vnd.oci.image.manifest.v1+json",
        size: 12_500_000
      )
    ),
    ContentView.ImageItem(
      reference: "docker.io/library/redis:7",
      fullSize: "45.2 MB",
      descriptor: ContentView.ImageItem.Descriptor(
        digest: "sha256:def4567890123456789abcdef0123456",
        mediaType: "application/vnd.oci.image.manifest.v1+json",
        size: 45_200_000
      )
    ),
  ]
}

extension ContentView.ResourceItem {
  static let previewVolumes: [ContentView.ResourceItem] = [
    ContentView.ResourceItem(
      id: "data",
      name: "data",
      status: "local",
      detail: "ext4",
      description: "/var/lib/container/volumes/data"
    ),
    ContentView.ResourceItem(
      id: "logs",
      name: "logs",
      status: "local",
      detail: "ext4",
      description: "/var/lib/container/volumes/logs"
    ),
  ]

  static let previewNetworks: [ContentView.ResourceItem] = [
    ContentView.ResourceItem(
      id: "default",
      name: "default",
      status: "running",
      detail: "vmnet",
      description: "192.168.64.0/24"
    )
  ]

  static let previewDNS: [ContentView.ResourceItem] = [
    ContentView.ResourceItem(
      id: "test.local",
      name: "test.local",
      status: "configured",
      detail: "/etc/resolver",
      description: "container DNS resolver"
    )
  ]

  static let previewRegistries: [ContentView.ResourceItem] = [
    ContentView.ResourceItem(
      id: "ghcr.io",
      name: "ghcr.io",
      status: "logged in",
      detail: "nickname",
      description: "modified Jan 5, 2026"
    )
  ]
}

extension ContentView.StatItem {
  static let preview: [ContentView.StatItem] = [
    ContentView.StatItem(
      id: "nginx-1",
      cpu: "0.05%",
      memory: "12 MB / 512 MB",
      network: "1.2 KB / 800 B",
      blockIO: "0 B / 4 KB",
      pids: "3"
    )
  ]
}
