import AppKit
import SwiftUI

extension ContentView {
  var logsView: some View {
    VStack(spacing: 0) {
      HStack {
        Picker("Container", selection: $selectedLogContainerID) {
          Text("Select Container").tag(
            Optional<ContainerItem.ID>.none
          )
          ForEach(containers) { container in
            Text(container.id).tag(Optional(container.id))
          }
        }
        .frame(maxWidth: 320)

        Stepper(
          "Lines: \(logLineCount)",
          value: $logLineCount,
          in: 50...2000,
          step: 50
        )
        Button("Reload") {
          logsCleared = false
          Task { await loadLogs() }
        }
        .disabled(selectedLogContainerID == nil || isWorking)
        Button("Clear") {
          logs = ""
          logsCleared = true
        }
        .disabled(logs.isEmpty)
        Spacer()
      }
      .padding(12)

      Divider()
      ScrollViewReader { proxy in
        ScrollView {
          VStack(alignment: .leading, spacing: 0) {
            Text(logs)
              .font(.system(.body, design: .monospaced))
              .textSelection(.enabled)
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding()
            Color.clear
              .frame(height: 1)
              .id("log-bottom")
          }
        }
        .onChange(of: logs) { _, _ in
          proxy.scrollTo("log-bottom", anchor: .bottom)
        }
      }
      .background(Color(nsColor: .textBackgroundColor))
    }
    .navigationTitle("Logs")
    .onChange(of: selectedLogContainerID) { _, _ in
      logsCleared = false
      Task { await loadLogs(showSpinner: false) }
    }
    .onChange(of: logLineCount) { _, _ in
      logsCleared = false
    }
  }
}

#Preview("Logs") {
  ContentView(
    selection: .logs,
    containers: ContentView.ContainerItem.preview,
    logs: """
      2026-05-05T10:15:32 INFO  starting nginx
      2026-05-05T10:15:33 INFO  worker process 1 started
      2026-05-05T10:15:34 INFO  ready for connections
      2026-05-05T10:15:40 INFO  GET /healthz 200
      """
  )
  .frame(width: 1100, height: 720)
}
