import ContainerAPIClient
import Foundation

public enum ContainerSystemState: Equatable {
  case running
  case unavailable(String)

  public var isRunning: Bool {
    if case .running = self { return true }
    return false
  }

  public var menuTitle: String {
    isRunning ? "Container is running" : "Container is not running"
  }

  public var statusTitle: String {
    isRunning ? "running" : "stopped or unavailable"
  }
}

public enum ContainerSystemService {
  public static func state() async -> ContainerSystemState {
    do {
      _ = try await ClientHealthCheck.ping(timeout: .seconds(5))
      return .running
    } catch {
      return .unavailable("apiserver is not responding: \(error)")
    }
  }

  public static func details() async -> (state: ContainerSystemState, details: String) {
    do {
      let health = try await ClientHealthCheck.ping(timeout: .seconds(5))
      return (
        .running,
        """
        status             running
        appRoot            \(health.appRoot.path(percentEncoded: false))
        installRoot        \(health.installRoot.path(percentEncoded: false))
        logRoot            \(health.logRoot?.string ?? "")
        apiserver.version  \(health.apiServerVersion)
        apiserver.commit   \(health.apiServerCommit)
        apiserver.build    \(health.apiServerBuild)
        apiserver.appName  \(health.apiServerAppName)
        """
      )
    } catch {
      let message = "apiserver is not responding: \(error)"
      return (.unavailable(message), message)
    }
  }

  public static func start() async throws -> String {
    let output = try await runContainerCLI(["system", "start"])
    return output.isEmpty ? "Started container services." : output
  }

  public static func stop() async throws -> String {
    let output = try await runContainerCLI(["system", "stop"])
    return output.isEmpty ? "Stopped container services." : output
  }

  public static func restart() async throws -> String {
    _ = try await runContainerCLI(["system", "stop"])
    _ = try await runContainerCLI(["system", "start"])
    return "Restarted container services."
  }

  @discardableResult
  public static func runContainerCLI(
    _ arguments: [String],
    asAdmin: Bool = false
  ) async throws -> String {
    guard let cliPath = resolveContainerCLI() else {
      let searchedPaths = containerCLISearchPaths().joined(separator: ", ")
      throw NSError(
        domain: "ContainerCLI",
        code: -1,
        userInfo: [
          NSLocalizedDescriptionKey:
            "container CLI not found. Searched: \(searchedPaths)"
        ]
      )
    }

    return try await Task.detached {
      let process = Process()
      let pipe = Pipe()
      process.standardOutput = pipe
      process.standardError = pipe

      if asAdmin {
        let shellCommand = ([cliPath] + arguments)
          .map { arg in
            "'" + arg.replacingOccurrences(of: "'", with: "'\\''") + "'"
          }
          .joined(separator: " ")
        let appleScript =
          "do shell script \""
          + shellCommand
          .replacingOccurrences(of: "\\", with: "\\\\")
          .replacingOccurrences(of: "\"", with: "\\\"")
          + "\" with administrator privileges"
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", appleScript]
      } else {
        process.executableURL = URL(fileURLWithPath: cliPath)
        process.arguments = arguments
      }

      try process.run()
      process.waitUntilExit()

      let data = (try? pipe.fileHandleForReading.readToEnd()) ?? Data()
      let output =
        String(data: data, encoding: .utf8)?.trimmingCharacters(
          in: .whitespacesAndNewlines
        ) ?? ""

      if process.terminationStatus != 0 {
        throw NSError(
          domain: "ContainerCLI",
          code: Int(process.terminationStatus),
          userInfo: [
            NSLocalizedDescriptionKey: output.isEmpty
              ? "exit code \(process.terminationStatus)" : output
          ]
        )
      }
      return output
    }.value
  }

  private static func resolveContainerCLI() -> String? {
    let environment = ProcessInfo.processInfo.environment
    for key in ["CONTAINER_CLI_PATH", "CONTAINER_CLI"] {
      if let path = environment[key],
        FileManager.default.isExecutableFile(atPath: path)
      {
        return path
      }
    }

    return containerCLISearchPaths()
      .lazy
      .map { URL(fileURLWithPath: $0).appendingPathComponent("container").path }
      .first { FileManager.default.isExecutableFile(atPath: $0) }
  }

  private static func containerCLISearchPaths() -> [String] {
    let environment = ProcessInfo.processInfo.environment
    var paths = environment["PATH"]?
      .split(separator: ":")
      .map(String.init) ?? []

    paths.append(contentsOf: systemSearchPaths())
    paths.append(contentsOf: [
      "/opt/homebrew/bin/container",
      "/usr/local/bin/container",
      "/usr/bin/container",
      "/bin/container",
      "/usr/sbin/container",
      "/sbin/container",
    ].map { URL(fileURLWithPath: $0).deletingLastPathComponent().path })

    var seen = Set<String>()
    return paths.filter { path in
      !path.isEmpty && seen.insert(path).inserted
    }
  }

  private static func systemSearchPaths() -> [String] {
    var paths = readPathList(at: "/etc/paths")

    let pathsDirectory = URL(fileURLWithPath: "/etc/paths.d", isDirectory: true)
    if let entries = try? FileManager.default.contentsOfDirectory(
      at: pathsDirectory,
      includingPropertiesForKeys: nil
    ) {
      for entry in entries.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
        paths.append(contentsOf: readPathList(at: entry.path))
      }
    }

    return paths
  }

  private static func readPathList(at path: String) -> [String] {
    guard let contents = try? String(contentsOfFile: path, encoding: .utf8) else {
      return []
    }

    return contents
      .split(whereSeparator: \.isNewline)
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty && !$0.hasPrefix("#") }
  }
}
