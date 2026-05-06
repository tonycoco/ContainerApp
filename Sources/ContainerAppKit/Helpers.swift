import Foundation

extension ContentView {
  func formatBytes(_ bytes: UInt64) -> String {
    let formatter = ByteCountFormatter()
    formatter.countStyle = .binary
    return formatter.string(fromByteCount: Int64(bytes))
  }

  func formatBytes(_ bytes: Int64) -> String {
    let formatter = ByteCountFormatter()
    formatter.countStyle = .binary
    return formatter.string(fromByteCount: bytes)
  }

  func tailLines(_ text: String, count: Int) -> String {
    text.split(separator: "\n", omittingEmptySubsequences: false)
      .suffix(count)
      .joined(separator: "\n")
  }

  func shortDigest(_ digest: String) -> String {
    guard digest != "-" else { return digest }
    return String(digest.prefix(24))
  }
}
