import AppKit
import SwiftUI

extension ContentView {
  var imagesView: some View {
    VStack(spacing: 0) {
      Table(filteredImages, selection: $selectedImageID) {
        TableColumn("Reference", value: \.reference)
        TableColumn("Size", value: \.size)
        TableColumn("Digest") { image in
          Text(shortDigest(image.digest))
            .font(.system(.body, design: .monospaced))
        }
      }
      .contextMenu(forSelectionType: ImageItem.ID.self) { ids in
        if let reference = ids.first {
          Button("Delete", role: .destructive) {
            pendingAction = .deleteImage(reference)
          }
        }
        Button("Clean Up Blobs", role: .destructive) {
          pendingAction = .cleanUpImageBlobs
        }
      }
      .overlay {
        if filteredImages.isEmpty {
          ContentUnavailableView(
            images.isEmpty ? "No Images" : "No Search Results",
            systemImage: "square.stack.3d.up",
            description: Text(
              images.isEmpty
                ? "Pull an image or build one externally."
                : "No images match \"\(normalizedSearchText)\"."
            )
          )
        }
      }

      Divider()
      HStack {
        Button("Pull...") { promptForImagePull() }
        Button("Delete") {
          if let selectedImageID {
            pendingAction = .deleteImage(selectedImageID)
          }
        }
        .disabled(selectedImageID == nil)
        Button("Clean Up Blobs") { pendingAction = .cleanUpImageBlobs }
        Spacer()
      }
      .padding(12)
      .disabled(isWorking)
    }
    .navigationTitle("Images")
  }

  var filteredImages: [ImageItem] {
    guard !normalizedSearchText.isEmpty else { return images }
    return images.filter { image in
      searchableText([
        image.reference,
        image.size,
        image.digest,
      ])
      .localizedCaseInsensitiveContains(normalizedSearchText)
    }
  }

  private func promptForImagePull() {
    let alert = NSAlert()
    alert.messageText = "Pull Image"
    alert.informativeText =
      "Enter an image reference, such as docker.io/library/nginx:alpine."
    alert.addButton(withTitle: "Pull")
    alert.addButton(withTitle: "Cancel")

    let field = NSTextField(
      frame: NSRect(x: 0, y: 0, width: 360, height: 24)
    )
    field.placeholderString = "image:tag"
    alert.accessoryView = field

    if alert.runModal() == .alertFirstButtonReturn {
      let reference = field.stringValue.trimmingCharacters(
        in: .whitespacesAndNewlines
      )
      guard !reference.isEmpty else { return }
      Task { await pullImage(reference) }
    }
  }
}

#Preview("Images") {
  ContentView(
    selection: .images,
    images: ContentView.ImageItem.preview
  )
  .frame(width: 1100, height: 720)
}
