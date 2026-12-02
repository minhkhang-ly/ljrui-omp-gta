import Foundation
import UIKit

@MainActor
final class ReSAEngineController: ObservableObject {
    static let shared = ReSAEngineController()

    @Published private(set) var isEngineReady: Bool = false
    @Published private(set) var isRunning: Bool = false
    @Published private(set) var stateToken: String = "idle"
    @Published private(set) var lastErrorMessage: String?

    private weak var launcherWindow: UIWindow?
    private var statusTimer: Timer?
    private var lastObservedGeneration: UInt64 = 0

    let documentsRootURL: URL

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.documentsRootURL = docs
    }

    func bootstrap() {
        let path = documentsRootURL.path
        // alyn_resa.framework EngineApi->isAvailable() reads getenv("GAMEFILES")!
        setenv("GAMEFILES", path, 1)
        let ok = path.withCString { cPath in
            ReSAIOSConfigureDocumentsRoot(cPath)
        }
        prepareAlLoaderRuntime()
        refreshStatus()
        if !ok {
            lastErrorMessage = "Không thể cấu hình thư mục dữ liệu game: \(path)"
        }
    }

    func prepareAlLoaderRuntime() {
        let fm = FileManager.default
        let targetAlLoader = documentsRootURL.appendingPathComponent("al_loader", isDirectory: true)
        let targetLib = targetAlLoader.appendingPathComponent("lib", isDirectory: true)

        try? fm.createDirectory(at: targetAlLoader, withIntermediateDirectories: true)

        // 1. Copy alloader.framework/al_loader/lib -> Documents/al_loader/lib if missing or manifest differs
        if let frameworksURL = Bundle.main.privateFrameworksURL {
            let sourceLib = frameworksURL
                .appendingPathComponent("alloader.framework", isDirectory: true)
                .appendingPathComponent("al_loader", isDirectory: true)
                .appendingPathComponent("lib", isDirectory: true)

            if fm.fileExists(atPath: sourceLib.path) {
                let srcManifest = sourceLib.appendingPathComponent(".al_lib_manifest")
                let dstManifest = targetLib.appendingPathComponent(".al_lib_manifest")
                let needsCopy: Bool = {
                    guard let s = try? Data(contentsOf: srcManifest),
                          let d = try? Data(contentsOf: dstManifest) else { return true }
                    return s != d
                }()

                if needsCopy {
                    try? fm.removeItem(at: targetLib)
                    try? fm.copyItem(at: sourceLib, to: targetLib)
                }
            }
        }

        // 2. Copy bundled Ljrui-OMP Lua scripts (quick_commands.lua, etc.) if not yet present
        if let bundleScripts = Bundle.main.resourceURL?.appendingPathComponent("Scripts", isDirectory: true),
           let files = try? fm.contentsOfDirectory(at: bundleScripts, includingPropertiesForKeys: nil) {
            for file in files where file.pathExtension.lowercased() == "lua" {
                let dest = targetAlLoader.appendingPathComponent(file.lastPathComponent)
                if !fm.fileExists(atPath: dest.path) {
                    try? fm.copyItem(at: file, to: dest)
                }
            }
        }
    }

    func refreshStatus() {
        var status = ReSAIOSHostStatus()
        let copied = ReSAIOSHostCopyStatus(&status, MemoryLayout<ReSAIOSHostStatus>.size)
        if copied {
            let tokenPtr = ReSAIOSHostStateToken(status.state)
            self.stateToken = tokenPtr.map { String(cString: $0) } ?? "unknown(\(status.state))"
            self.isRunning = (status.is_active != 0)
            self.isEngineReady = ReSAIOSBootstrapReady() && (status.can_start != 0 || status.is_active != 0)
        } else {
            self.isEngineReady = ReSAIOSBootstrapReady()
            self.isRunning = false
            self.stateToken = "unavailable"
        }
    }

    func startMultiplayer(
        nickname: String,
        host: String,
        port: Int,
        password: String = "",
        serverName: String = "Ljrui-OMP Hard Roleplay"
    ) -> Bool {
        lastErrorMessage = nil
        bootstrap()

        guard ReSAIOSBootstrapReady() else {
            let statusStr = ReSAIOSBootstrapStatus().map { String(cString: $0) } ?? "unknown"
            lastErrorMessage = "Engine chưa sẵn sàng (BootstrapStatus: \(statusStr))."
            return false
        }

        guard (1...65535).contains(port) else {
            lastErrorMessage = "Cổng máy chủ không hợp lệ: \(port)"
            return false
        }

        // Save current launcher window so we can restore it after the game exits
        launcherWindow = currentKeyWindow()

        let resolvedHost = resolveIPv4(host)
        let docsPath = documentsRootURL.path
        let nowUnix = Int64(Date().timeIntervalSince1970)

        let resultCode: Int32 = docsPath.withCString { cDocs in
            nickname.withCString { cNick in
                resolvedHost.withCString { cHost in
                    password.withCString { cPass in
                        serverName.withCString { cServer in
                            "".withCString { cEmpty in
                                var params = ReSAIOSStartParams(
                                    struct_size: UInt32(MemoryLayout<ReSAIOSStartParams>.size),
                                    _pad0: 0,
                                    documents_root: cDocs,
                                    nickname: cNick,
                                    host: cHost,
                                    password: cPass,
                                    server_name: cServer,
                                    session_token: cEmpty,
                                    port: Int32(port),
                                    singleplayer: 0,
                                    _pad1: (0, 0, 0),
                                    _reserved0: 0,
                                    session_expires_at: 0,
                                    launch_proof: cEmpty,
                                    launch_nonce: cEmpty,
                                    launch_unix_seconds: nowUnix
                                )
                                return ReSAIOSHostStart(&params)
                            }
                        }
                    }
                }
            }
        }

        refreshStatus()

        if resultCode == Int32(ReSAIOSStartResultOK.rawValue) {
            lastObservedGeneration = ReSAIOSHostRunGeneration()
            startObservingGameLifecycle()
            return true
        } else {
            lastErrorMessage = describeStartError(resultCode)
            return false
        }
    }

    func requestStop() {
        _ = ReSAIOSHostRequestStop()
        refreshStatus()
    }

    func readDebugLog() -> String {
        let candidates = [
            documentsRootURL.appendingPathComponent("resa_debug.log"),
            documentsRootURL.appendingPathComponent("resa_debug_recent.log"),
            documentsRootURL.appendingPathComponent("al_loader/alloader.log")
        ]
        var chunks: [String] = []
        for url in candidates {
            if let text = try? String(contentsOf: url, encoding: .utf8), !text.isEmpty {
                chunks.append("=== \(url.lastPathComponent) ===\n\(text.suffix(8000))")
            }
        }
        return chunks.isEmpty ? "Chưa có file log nào trong Documents." : chunks.joined(separator: "\n\n")
    }

    func missingMobileSAFiles() -> [String] {
        let fm = FileManager.default
        let required = [
            "textures/game.bin",
            "textures/game.img",
            "textures/multiplayer.img",
            "TEXT/american.gxt",
            "data/handling.cfg",
            "anim/ped.ifp",
            "audio/STREAMS/AMBIENCE.osw"
        ]
        return required.filter { rel in
            !fm.fileExists(atPath: documentsRootURL.appendingPathComponent(rel).path)
        }
    }

    private func startObservingGameLifecycle() {
        statusTimer?.invalidate()
        statusTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let wasRunning = self.isRunning
                self.refreshStatus()
                if wasRunning && !self.isRunning {
                    self.statusTimer?.invalidate()
                    self.statusTimer = nil
                    self.launcherWindow?.makeKeyAndVisible()
                }
            }
        }
    }

    private func resolveIPv4(_ host: String) -> String {
        var hints = addrinfo()
        hints.ai_family = AF_INET
        hints.ai_socktype = SOCK_DGRAM
        var res: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(host, nil, &hints, &res) == 0, let first = res else {
            return host
        }
        defer { freeaddrinfo(res) }
        var addr = first.pointee.ai_addr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee.sin_addr }
        var buf = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        if inet_ntop(AF_INET, &addr, &buf, socklen_t(INET_ADDRSTRLEN)) != nil {
            return String(cString: buf)
        }
        return host
    }

    private func currentKeyWindow() -> UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }

    private func describeStartError(_ code: Int32) -> String {
        switch code {
        case Int32(ReSAIOSStartResultInvalidParams.rawValue):
            return "Tham số khởi chạy không hợp lệ (kiểm tra tên nhân vật / IP / port)."
        case Int32(ReSAIOSStartResultNotConfigured.rawValue):
            return "Chưa cấu hình Documents root cho engine."
        case Int32(ReSAIOSStartResultRootMismatch.rawValue):
            return "Đường dẫn Documents root không khớp."
        case Int32(ReSAIOSStartResultEngineUnavailable.rawValue):
            let logTail = readDebugLog().split(separator: "\n").suffix(6).joined(separator: "\n")
            return "Engine chưa sẵn sàng (mã 4). Chi tiết:\n\(logTail)"
        case Int32(ReSAIOSStartResultAlreadyRunning.rawValue):
            return "Trò chơi đang chạy."
        case Int32(ReSAIOSStartResultDispatchFailed.rawValue):
            return "Không thể khởi chạy engine trên Main RunLoop."
        default:
            return "Lỗi khởi chạy engine (mã \(code))."
        }
    }
}
