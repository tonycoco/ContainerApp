import AppKit
import ContainerAppKit
import SwiftUI

@main
struct ContainerApp: App {
  @Environment(\.openWindow) private var openWindow
  @StateObject private var menuBarModel = MenuBarModel()

  var body: some Scene {
    Window("ContainerApp", id: "dashboard") {
      ContentView()
        .frame(minWidth: 1050, minHeight: 680)
    }
    .windowStyle(.titleBar)
    .commands {
      CommandGroup(replacing: .newItem) {}
    }

    MenuBarExtra {
      Label {
        Text(menuBarModel.state.menuTitle)
      } icon: {
        Image(nsImage: statusLightImage)
      }
      .disabled(true)

      Divider()

      Button("Dashboard") {
        openWindow(id: "dashboard")
        NSApplication.shared.activate()
      }

      Button("Restart") {
        Task { await menuBarModel.restart() }
      }
      .disabled(menuBarModel.isRestarting)

      Divider()

      Button("Quit ContainerApp") {
        NSApplication.shared.terminate(nil)
      }
    } label: {
      Image(systemName: menuBarModel.state.isRunning ? "shippingbox.fill" : "shippingbox")
    }
  }

  private var statusColor: NSColor {
    menuBarModel.state.isRunning ? .systemGreen : .systemRed
  }

  private var statusLightImage: NSImage {
    let image = NSImage(size: NSSize(width: 12, height: 12))
    image.lockFocus()
    statusColor.setFill()
    NSBezierPath(ovalIn: NSRect(x: 2, y: 2, width: 8, height: 8)).fill()
    image.unlockFocus()
    image.isTemplate = false
    return image
  }

}
