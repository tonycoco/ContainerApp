import AppKit
import ContainerAppKit
import Foundation

@MainActor
final class MenuBarModel: ObservableObject {
  @Published private(set) var state: ContainerSystemState = .unavailable("Checking...")
  @Published private(set) var isRestarting = false

  private var refreshTask: Task<Void, Never>?

  init() {
    refreshTask = Task { [weak self] in
      await self?.refreshLoop()
    }
  }

  deinit {
    refreshTask?.cancel()
  }

  func refresh() async {
    state = await ContainerSystemService.state()
  }

  func restart() async {
    isRestarting = true
    defer { isRestarting = false }

    do {
      _ = try await ContainerSystemService.restart()
    } catch {
      state = .unavailable(error.localizedDescription)
    }

    await refresh()
  }

  private func refreshLoop() async {
    await refresh()
    while !Task.isCancelled {
      try? await Task.sleep(for: .seconds(5))
      await refresh()
    }
  }
}
