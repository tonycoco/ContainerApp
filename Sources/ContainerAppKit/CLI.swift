import Foundation

extension ContentView {
  func startSystem() async {
    isWorking = true
    defer { isWorking = false }

    do {
      lastCommandOutput = try await ContainerSystemService.start()
    } catch {
      lastCommandOutput = "System start failed: \(error.localizedDescription)"
    }

    await refreshAll()
  }

  func stopSystem() async {
    isWorking = true
    defer { isWorking = false }

    do {
      lastCommandOutput = try await ContainerSystemService.stop()
    } catch {
      lastCommandOutput = "System stop failed: \(error.localizedDescription)"
    }

    await refreshAll()
  }

  func restartSystem() async {
    isWorking = true
    defer { isWorking = false }

    do {
      lastCommandOutput = try await ContainerSystemService.restart()
    } catch {
      lastCommandOutput = "System restart failed: \(error.localizedDescription)"
    }

    await refreshAll()
  }

  func deleteDNSDomain(_ domain: String) async {
    isWorking = true
    defer { isWorking = false }

    do {
      _ = try await ContainerSystemService.runContainerCLI(
        ["system", "dns", "delete", domain],
        asAdmin: true
      )
      lastCommandOutput = "Deleted DNS domain \(domain)."
    } catch {
      lastCommandOutput = "DNS delete failed: \(error.localizedDescription)"
    }

    await refreshAll()
  }
}
