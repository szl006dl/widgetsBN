import AppKit
import UniformTypeIdentifiers

@MainActor
final class CryptoIconStore {
    private let fileManager = FileManager.default

    func chooseAndStoreIcon(for symbol: String) -> String? {
        let panel = NSOpenPanel()
        panel.title = "Choose Icon for \(symbol)"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.png, .jpeg, .gif, .svg, .webP]

        guard panel.runModal() == .OK, let url = panel.url else { return nil }

        do {
            return try persistIcon(at: url, for: symbol)
        } catch {
            return nil
        }
    }

    func removeStoredIcon(at path: String?) {
        guard let path else { return }
        try? fileManager.removeItem(atPath: path)
    }

    private func persistIcon(at url: URL, for symbol: String) throws -> String {
        let iconsDirectory = try iconsDirectoryURL()
        let fileExtension = url.pathExtension.isEmpty ? "png" : url.pathExtension
        let destinationURL = iconsDirectory.appendingPathComponent("\(symbol.lowercased()).\(fileExtension)")

        if fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.removeItem(at: destinationURL)
        }

        try fileManager.copyItem(at: url, to: destinationURL)
        return destinationURL.path
    }

    private func iconsDirectoryURL() throws -> URL {
        let baseURL = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = baseURL
            .appendingPathComponent("WidgetsForBinance", isDirectory: true)
            .appendingPathComponent("Icons", isDirectory: true)

        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        return directory
    }
}
