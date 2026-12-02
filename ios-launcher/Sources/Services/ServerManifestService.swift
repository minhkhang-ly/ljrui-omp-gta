import CryptoKit
import Foundation
import ZIPFoundation

struct ServerManifest: Codable {
    let version: String
    let serverIp: String
    let serverPort: Int
    let baseZipUrl: String
    let iosBaseZipUrl: String?
    let baseZipSha256: String?
    let filesManifestUrl: String?
    let filesBaseUrl: String?

    var effectiveIOSBaseZipUrl: String {
        if let ios = iosBaseZipUrl, !ios.isEmpty {
            return ios
        }
        return baseZipUrl
    }

    static let defaultLjrui = ServerManifest(
        version: "1.0.0",
        serverIp: "omp.ljrui.id.vn",
        serverPort: 7777,
        baseZipUrl: "http://ompfile.ljrui.id.vn:8088/base_game.zip",
        iosBaseZipUrl: "http://ompfile.ljrui.id.vn:8088/ios_base_game.zip",
        baseZipSha256: nil,
        filesManifestUrl: "http://ompfile.ljrui.id.vn:8088/files_manifest.json",
        filesBaseUrl: "http://ompfile.ljrui.id.vn:8088/updates"
    )
}

struct FilesManifest: Codable {
    struct Entry: Codable {
        let path: String
        let size: Int64
        let sha256: String
    }
    let generatedAt: String?
    let fileCount: Int?
    let files: [Entry]
}

@MainActor
final class ServerManifestService: NSObject, ObservableObject {
    static let manifestEndpoint = URL(string: "http://ompfile.ljrui.id.vn:8088/manifest.json")!

    // Windows-only PC binaries in files_manifest.json are skipped on iOS.
    private static let skippedPCExtensions: Set<String> = ["dll", "asi", "exe", "ico", "bat", "pdb"]

    @Published var manifest: ServerManifest = .defaultLjrui
    @Published var isGameInstalled: Bool = false
    @Published var isBusy: Bool = false
    @Published var progress: Double = 0.0
    @Published var statusText: String = "Sẵn sàng kiểm tra dữ liệu game"
    @Published var errorMessage: String?

    private let documentsRoot: URL

    init(documentsRoot: URL) {
        self.documentsRoot = documentsRoot
        super.init()
        checkGameInstalled()
    }

    func checkGameInstalled() {
        let fm = FileManager.default
        let requiredMobile = [
            "textures/game.bin",
            "textures/game.img",
            "TEXT/american.gxt",
            "data/handling.cfg",
            "audio/STREAMS/AMBIENCE.osw"
        ]
        let missing = requiredMobile.filter { !fm.fileExists(atPath: documentsRoot.appendingPathComponent($0).path) }
        isGameInstalled = missing.isEmpty
        if isGameInstalled && !isBusy {
            statusText = "Đã cài đặt đủ dữ liệu MobileSA"
        } else if !isBusy {
            let hasPC = fm.fileExists(atPath: documentsRoot.appendingPathComponent("models/gta3.img").path)
            if hasPC {
                statusText = "Phát hiện dữ liệu bản PC — iOS cần bộ dữ liệu MobileSA (thiếu \(missing.first ?? "textures/game.bin"))"
            } else {
                statusText = "Chưa có dữ liệu MobileSA (tải ios_base_game.zip hoặc chép vào Tệp > Ljrui-OMP)"
            }
        }
    }

    func fetchManifest() async {
        do {
            var req = URLRequest(url: Self.manifestEndpoint)
            req.cachePolicy = .reloadIgnoringLocalCacheData
            req.timeoutInterval = 12
            let (data, _) = try await URLSession.shared.data(for: req)
            let decoded = try JSONDecoder().decode(ServerManifest.self, from: data)
            self.manifest = decoded
            self.errorMessage = nil
        } catch {
            // Keep default Ljrui-OMP endpoint if offline or temporary failure
            self.manifest = .defaultLjrui
        }
    }

    func installOrUpdateGame() async {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil
        progress = 0

        defer {
            isBusy = false
            checkGameInstalled()
        }

        await fetchManifest()

        do {
            if !isGameInstalled {
                guard let zipURL = URL(string: manifest.effectiveIOSBaseZipUrl) else {
                    throw NSError(domain: "LjruiOMP", code: 1, userInfo: [NSLocalizedDescriptionKey: "URL dữ liệu game iOS không hợp lệ."])
                }
                try await downloadAndExtractBaseGame(from: zipURL)
            }

            if let filesUrlStr = manifest.filesManifestUrl,
               let filesUrl = URL(string: filesUrlStr),
               let baseUrlStr = manifest.filesBaseUrl {
                try await syncUpdateFiles(manifestURL: filesUrl, baseURLString: baseUrlStr)
            }

            progress = 1.0
            statusText = "Cập nhật hoàn tất! Sẵn sàng vào thành phố."
        } catch {
            errorMessage = error.localizedDescription
            statusText = "Cập nhật thất bại"
        }
    }

    private func downloadAndExtractBaseGame(from url: URL) async throws {
        statusText = "Đang tải dữ liệu gốc (base_game.zip)..."
        let tempZip = FileManager.default.temporaryDirectory.appendingPathComponent("ljrui_base_game.zip")
        try? FileManager.default.removeItem(at: tempZip)

        let downloader = StreamingDownloader { [weak self] frac, written, total in
            Task { @MainActor in
                guard let self else { return }
                self.progress = frac * 0.75
                let mbDone = Double(written) / (1024 * 1024)
                let mbTotal = Double(max(total, 1)) / (1024 * 1024)
                self.statusText = String(format: "Đang tải game: %.0f / %.0f MB (%.0f%%)", mbDone, mbTotal, frac * 100)
            }
        }
        try await downloader.download(from: url, to: tempZip)

        statusText = "Đang giải nén dữ liệu game..."
        let docsRoot = self.documentsRoot
        try await Task.detached(priority: .userInitiated) { [weak self] in
            let archive = try Archive(url: tempZip, accessMode: .read)
            let fm = FileManager.default
            let entries = Array(archive)
            let totalCount = max(entries.count, 1)

            for (idx, entry) in entries.enumerated() {
                var relPath = entry.path.replacingOccurrences(of: "\\", with: "/")
                // Strip the single wrapper folder "Grand Theft Auto San Andreas/" from PC base_game.zip
                if relPath.hasPrefix("Grand Theft Auto San Andreas/") {
                    relPath = String(relPath.dropFirst("Grand Theft Auto San Andreas/".count))
                }
                if relPath.isEmpty || relPath.hasSuffix("/") { continue }

                let ext = URL(fileURLWithPath: relPath).pathExtension.lowercased()
                if Self.skippedPCExtensions.contains(ext) { continue }

                let destURL = docsRoot.appendingPathComponent(relPath)
                try fm.createDirectory(at: destURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                if fm.fileExists(atPath: destURL.path) {
                    try fm.removeItem(at: destURL)
                }
                _ = try archive.extract(entry, to: destURL)

                if idx % 20 == 0 || idx == totalCount - 1 {
                    let frac = Double(idx + 1) / Double(totalCount)
                    await MainActor.run { [weak self] in
                        self?.progress = 0.75 + frac * 0.20
                        self?.statusText = "Đang giải nén: \(idx + 1)/\(totalCount) tệp..."
                    }
                }
            }
            try? fm.removeItem(at: tempZip)
        }.value
    }

    private func syncUpdateFiles(manifestURL: URL, baseURLString: String) async throws {
        statusText = "Đang kiểm tra bản cập nhật máy chủ..."
        var req = URLRequest(url: manifestURL)
        req.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, _) = try await URLSession.shared.data(for: req)
        let filesManifest = try JSONDecoder().decode(FilesManifest.self, from: data)

        let iosEntries = filesManifest.files.filter { entry in
            let ext = URL(fileURLWithPath: entry.path).pathExtension.lowercased()
            return !Self.skippedPCExtensions.contains(ext)
        }

        guard !iosEntries.isEmpty else { return }

        let fm = FileManager.default
        let trimmedBase = baseURLString.hasSuffix("/") ? String(baseURLString.dropLast()) : baseURLString

        for (index, entry) in iosEntries.enumerated() {
            let cleanRel = entry.path.replacingOccurrences(of: "\\", with: "/")
            let dest = documentsRoot.appendingPathComponent(cleanRel)

            if fm.fileExists(atPath: dest.path),
               let localHash = sha256Hex(of: dest),
               localHash.caseInsensitiveCompare(entry.sha256) == .orderedSame {
                continue
            }

            statusText = "Đang tải tệp cập nhật (\(index + 1)/\(iosEntries.count)): \(cleanRel)"
            let encoded = cleanRel.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? cleanRel
            guard let fileURL = URL(string: "\(trimmedBase)/\(encoded)") else { continue }

            let (fileData, _) = try await URLSession.shared.data(from: fileURL)
            try fm.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fileData.write(to: dest, options: .atomic)
            progress = 0.95 + (Double(index + 1) / Double(iosEntries.count)) * 0.05
        }
    }

    private func sha256Hex(of fileURL: URL) -> String? {
        guard let stream = InputStream(url: fileURL) else { return nil }
        stream.open()
        defer { stream.close() }
        var hasher = SHA256()
        let bufferSize = 65_536
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufferSize)
            if read <= 0 { break }
            hasher.update(bufferPointer: UnsafeRawBufferPointer(start: buffer, count: read))
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

private final class StreamingDownloader: NSObject, URLSessionDownloadDelegate {
    private let onProgress: (Double, Int64, Int64) -> Void
    private var continuation: CheckedContinuation<Void, Error>?
    private var destinationURL: URL?

    init(onProgress: @escaping (Double, Int64, Int64) -> Void) {
        self.onProgress = onProgress
    }

    func download(from url: URL, to destination: URL) async throws {
        self.destinationURL = destination
        let session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            self.continuation = cont
            session.downloadTask(with: url).resume()
        }
        session.finishTasksAndInvalidate()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        let frac = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        onProgress(frac, totalBytesWritten, totalBytesExpectedToWrite)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let dest = destinationURL else { return }
        do {
            try? FileManager.default.removeItem(at: dest)
            try FileManager.default.moveItem(at: location, to: dest)
            continuation?.resume()
            continuation = nil
        } catch {
            continuation?.resume(throwing: error)
            continuation = nil
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            continuation?.resume(throwing: error)
            continuation = nil
        }
    }
}
