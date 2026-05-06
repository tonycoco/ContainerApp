// swift-tools-version: 6.0

import PackageDescription

let package = Package(
  name: "ContainerApp",
  platforms: [
    .macOS("26.0")
  ],
  products: [
    .executable(name: "ContainerApp", targets: ["ContainerApp"]),
    .library(name: "ContainerAppKit", targets: ["ContainerAppKit"]),
  ],
  dependencies: [
    .package(url: "https://github.com/apple/container.git", exact: "0.12.3"),
    .package(url: "https://github.com/apple/containerization.git", exact: "0.31.0"),
  ],
  targets: [
    .executableTarget(
      name: "ContainerApp",
      dependencies: ["ContainerAppKit"],
      linkerSettings: [
        .linkedFramework("SwiftUI"),
        .linkedFramework("AppKit"),
      ]
    ),
    .target(
      name: "ContainerAppKit",
      dependencies: [
        .product(name: "ContainerAPIClient", package: "container"),
        .product(name: "ContainerResource", package: "container"),
        .product(name: "ContainerizationOCI", package: "containerization"),
      ],
      linkerSettings: [
        .linkedFramework("SwiftUI"),
        .linkedFramework("AppKit"),
      ]
    ),
  ]
)
