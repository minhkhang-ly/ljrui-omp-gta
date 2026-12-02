import SwiftUI

struct LauncherView: View {
    @StateObject private var engine = ReSAEngineController.shared
    @StateObject private var updater: ServerManifestService

    @AppStorage("ljrui_nickname") private var nickname: String = ""
    @AppStorage("ljrui_password") private var serverPassword: String = ""

    @State private var showLogs = false
    @State private var showSettings = false
    @State private var alertMessage: String?

    private let bgNavy = Color(red: 0.043, green: 0.059, blue: 0.090)       // #0B0F17
    private let cardNavy = Color(red: 0.063, green: 0.082, blue: 0.129)     // #101521
    private let gold = Color(red: 0.984, green: 0.749, blue: 0.141)         // #FBBF24
    private let goldDeep = Color(red: 0.960, green: 0.620, blue: 0.043)     // #F59E0B

    init() {
        let docs = ReSAEngineController.shared.documentsRootURL
        _updater = StateObject(wrappedValue: ServerManifestService(documentsRoot: docs))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                bgNavy.ignoresSafeArea()

                if UIImage(named: "HeroBg") != nil {
                    Image("HeroBg")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .ignoresSafeArea()
                        .opacity(0.26)
                }

                LinearGradient(
                    colors: [bgNavy.opacity(0.55), bgNavy.opacity(0.90), bgNavy.opacity(0.98)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                let isLandscape = geo.size.width > geo.size.height

                ScrollView(showsIndicators: false) {
                    if isLandscape {
                        HStack(alignment: .center, spacing: 18) {
                            VStack(spacing: 14) {
                                headerSection(compact: true)
                                serverCard
                                nicknameCard
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: 14) {
                                gameDataCard
                                playButton
                                footerActions
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                        .frame(minHeight: geo.size.height)
                    } else {
                        VStack(spacing: 16) {
                            headerSection(compact: false)
                            serverCard
                            nicknameCard
                            gameDataCard
                            playButton
                            footerActions
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 20)
                        .frame(maxWidth: min(geo.size.width, 520))
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            engine.bootstrap()
            updater.checkGameInstalled()
            Task { await updater.fetchManifest() }
        }
        .alert("Thông báo", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button("Đóng", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
        .sheet(isPresented: $showLogs) {
            LogSheetView(logText: engine.readDebugLog())
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView(
                serverPassword: $serverPassword,
                documentsPath: engine.documentsRootURL.path,
                engineState: engine.stateToken
            )
        }
    }

    private func headerSection(compact: Bool) -> some View {
        HStack(spacing: 14) {
            if UIImage(named: "Logo") != nil {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: compact ? 58 : 74, height: compact ? 58 : 74)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(gold.opacity(0.6), lineWidth: 1.5)
                    )
                    .shadow(color: gold.opacity(0.25), radius: 10)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("LJRUI-OMP")
                    .font(.system(size: compact ? 22 : 26, weight: .black, design: .rounded))
                    .foregroundColor(gold)
                    .tracking(1.6)

                Text("HARD ROLEPLAY • iOS LAUNCHER")
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .tracking(1.2)
            }
            Spacer()
        }
    }

    private var serverCard: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(engine.isEngineReady ? Color.green : Color.orange)
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text("Ljrui-OMP Hard Roleplay")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text("\(updater.manifest.serverIp):\(String(updater.manifest.serverPort))")
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundColor(gold)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text("v\(updater.manifest.version)")
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(gold.opacity(0.16))
                .foregroundColor(gold)
                .clipShape(Capsule())
        }
        .padding(14)
        .background(cardNavy.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(gold.opacity(0.30), lineWidth: 1)
        )
    }

    private var nicknameCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("TÊN NHÂN VẬT (CHUẨN Ho_Ten)")
                .font(.caption2.weight(.bold))
                .foregroundColor(.white.opacity(0.7))

            TextField("VD: Minh_Khang", text: $nickname)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .font(.system(.body, design: .monospaced))
                .padding(11)
                .background(bgNavy.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isValidRoleplayName ? gold.opacity(0.55) : Color.white.opacity(0.16), lineWidth: 1)
                )

            if !nickname.isEmpty && !isValidRoleplayName {
                Text("Tên nhân vật cần định dạng Ho_Ten (3–20 ký tự, không dấu, có '_').")
                    .font(.caption2)
                    .foregroundColor(.orange)
            }
        }
        .padding(14)
        .background(cardNavy.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var gameDataCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("DỮ LIỆU TRÒ CHƠI")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Text(updater.isGameInstalled ? "Đã sẵn sàng" : "Chưa cài đặt")
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(updater.isGameInstalled ? .green : .orange)
            }

            Text(updater.statusText)
                .font(.caption)
                .foregroundColor(.white.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)

            if updater.isBusy {
                ProgressView(value: updater.progress)
                    .tint(gold)
            }

            if let err = updater.errorMessage {
                Text(err)
                    .font(.caption2)
                    .foregroundColor(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                Task { await updater.installOrUpdateGame() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: updater.isGameInstalled ? "arrow.triangle.2.circlepath" : "arrow.down.circle.fill")
                    Text(updater.isBusy ? "Đang xử lý..." : (updater.isGameInstalled ? "Kiểm tra & Cập nhật tệp server" : "Tải dữ liệu game (base_game.zip)"))
                        .font(.footnote.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.09))
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(updater.isBusy)
        }
        .padding(14)
        .background(cardNavy.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var playButton: some View {
        Button {
            launchGame()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "play.fill")
                Text(engine.isRunning ? "ĐANG CHẠY TRÒ CHƠI..." : "VÀO THÀNH PHỐ")
                    .font(.headline.weight(.black))
                    .tracking(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                LinearGradient(colors: [gold, goldDeep], startPoint: .leading, endPoint: .trailing)
            )
            .foregroundColor(bgNavy)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: gold.opacity(0.35), radius: 12, y: 4)
        }
        .disabled(updater.isBusy || engine.isRunning)
        .opacity((updater.isBusy || engine.isRunning) ? 0.55 : 1.0)
    }

    private var footerActions: some View {
        HStack(spacing: 12) {
            Button {
                showSettings = true
            } label: {
                Label("Cài đặt", systemImage: "gearshape")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(cardNavy.opacity(0.88))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            Button {
                showLogs = true
            } label: {
                Label("Xem Log", systemImage: "doc.text.magnifyingglass")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(cardNavy.opacity(0.88))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private var isValidRoleplayName: Bool {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (3...20).contains(trimmed.count), trimmed.contains("_") else { return false }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")
        return trimmed.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    private func launchGame() {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isValidRoleplayName else {
            alertMessage = "Vui lòng nhập tên nhân vật hợp lệ theo định dạng Ho_Ten (VD: Minh_Khang)."
            return
        }
        guard updater.isGameInstalled else {
            alertMessage = "Chưa tìm thấy dữ liệu GTA:SA trong thư mục Documents. Hãy bấm 'Tải dữ liệu game' hoặc chép thủ công qua ứng dụng Tệp (Files) → Trên iPhone → Ljrui-OMP."
            return
        }

        let started = engine.startMultiplayer(
            nickname: trimmed,
            host: updater.manifest.serverIp,
            port: updater.manifest.serverPort,
            password: serverPassword,
            serverName: "Ljrui-OMP Hard Roleplay"
        )
        if !started {
            alertMessage = engine.lastErrorMessage ?? "Không thể khởi chạy trò chơi."
        }
    }
}

private struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var serverPassword: String
    let documentsPath: String
    let engineState: String

    var body: some View {
        NavigationView {
            Form {
                Section("Kết nối máy chủ") {
                    SecureField("Mật khẩu server (để trống nếu không có)", text: $serverPassword)
                }
                Section("Thông tin Engine") {
                    HStack {
                        Text("Trạng thái Host")
                        Spacer()
                        Text(engineState)
                            .foregroundColor(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Thư mục dữ liệu (Documents)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(documentsPath)
                            .font(.caption2.monospaced())
                            .textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("Cài đặt Launcher")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }
}

private struct LogSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let logText: String

    var body: some View {
        NavigationView {
            ScrollView {
                Text(logText)
                    .font(.system(size: 11, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .textSelection(.enabled)
            }
            .navigationTitle("Nhật ký Engine")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }
}
