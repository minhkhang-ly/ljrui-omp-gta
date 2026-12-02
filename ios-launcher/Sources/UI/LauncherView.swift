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
        ZStack {
            bgNavy.ignoresSafeArea()

            if UIImage(named: "HeroBg") != nil {
                Image("HeroBg")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .opacity(0.24)
            }

            LinearGradient(
                colors: [bgNavy.opacity(0.65), bgNavy.opacity(0.95), bgNavy],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    headerSection
                    serverCard
                    nicknameCard
                    gameDataCard
                    playButton
                    footerActions
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
                .frame(maxWidth: 520)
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

    private var headerSection: some View {
        VStack(spacing: 10) {
            if UIImage(named: "Logo") != nil {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 84, height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(gold.opacity(0.55), lineWidth: 1.5)
                    )
                    .shadow(color: gold.opacity(0.25), radius: 14)
            }

            Text("LJRUI-OMP")
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundColor(gold)
                .tracking(2)

            Text("HARD ROLEPLAY • iOS LAUNCHER")
                .font(.caption.weight(.semibold))
                .foregroundColor(.white.opacity(0.65))
                .tracking(1.4)
        }
        .padding(.top, 8)
    }

    private var serverCard: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(engine.isEngineReady ? Color.green : Color.orange)
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 3) {
                Text("Ljrui-OMP Hard Roleplay")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("\(updater.manifest.serverIp):\(updater.manifest.serverPort)")
                    .font(.system(.subheadline, design: .monospaced))
                    .foregroundColor(gold)
            }

            Spacer()

            Text("v\(updater.manifest.version)")
                .font(.caption.weight(.bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(gold.opacity(0.16))
                .foregroundColor(gold)
                .clipShape(Capsule())
        }
        .padding(16)
        .background(cardNavy.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(gold.opacity(0.28), lineWidth: 1)
        )
    }

    private var nicknameCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TÊN NHÂN VẬT (CHUẨN Ho_Ten)")
                .font(.caption.weight(.bold))
                .foregroundColor(.white.opacity(0.7))

            TextField("VD: Minh_Khang", text: $nickname)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .font(.system(.body, design: .monospaced))
                .padding(12)
                .background(bgNavy.opacity(0.9))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isValidRoleplayName ? gold.opacity(0.55) : Color.white.opacity(0.15), lineWidth: 1)
                )

            if !nickname.isEmpty && !isValidRoleplayName {
                Text("Tên nhân vật cần định dạng Ho_Ten (3–20 ký tự, không dấu, có dấu gạch dưới '_').")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
        .padding(16)
        .background(cardNavy.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var gameDataCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("DỮ LIỆU TRÒ CHƠI")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                Text(updater.isGameInstalled ? "Đã sẵn sàng" : "Chưa cài đặt")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(updater.isGameInstalled ? .green : .orange)
            }

            Text(updater.statusText)
                .font(.footnote)
                .foregroundColor(.white.opacity(0.85))

            if updater.isBusy {
                ProgressView(value: updater.progress)
                    .tint(gold)
            }

            if let err = updater.errorMessage {
                Text(err)
                    .font(.caption)
                    .foregroundColor(.red)
            }

            Button {
                Task { await updater.installOrUpdateGame() }
            } label: {
                HStack {
                    Image(systemName: updater.isGameInstalled ? "arrow.triangle.2.circlepath" : "arrow.down.circle.fill")
                    Text(updater.isBusy ? "Đang xử lý..." : (updater.isGameInstalled ? "Kiểm tra & Cập nhật tệp server" : "Tải dữ liệu game (base_game.zip)"))
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(Color.white.opacity(0.08))
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(updater.isBusy)
        }
        .padding(16)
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
            .padding(.vertical, 16)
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
        HStack(spacing: 14) {
            Button {
                showSettings = true
            } label: {
                Label("Cài đặt", systemImage: "gearshape")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(.white.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(cardNavy.opacity(0.85))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            Button {
                showLogs = true
            } label: {
                Label("Xem Log", systemImage: "doc.text.magnifyingglass")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(.white.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(cardNavy.opacity(0.85))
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
