# Hướng dẫn Build & Ký file `Ljrui-OMP-iOS.ipa` bằng GitHub Actions

Workflow đã được cài đặt sẵn tại: `.github/workflows/build-ios-ipa.yml` (dựa trên script `deploy/build_ljrui_ios_ipa.ps1` có sẵn của server).

---

## Bước 1: Đẩy code lên GitHub (chỉ cần các file cần thiết)
Không đẩy các file nặng như `deploy/base_game.zip` (4,3 GB) hay database `scriptfiles/hardrp.db`. Chỉ cần repo có:
- `.github/workflows/build-ios-ipa.yml`
- `deploy/build_ljrui_ios_ipa.ps1`
- `launcher/Assets/logo.png`
- `launcher/Assets/hero_bg.jpg`

---

## Bước 2: Thêm Secret cho file IPA gốc
Vì file `resa-ios-1.2.1-*.ipa` (~58 MB) nên lưu ngoài repo (ví dụ đăng lên 1 GitHub Release riêng tư/công khai hoặc link tải trực tiếp từ server file của bạn):
1. Vào GitHub Repo → **Settings → Secrets and variables → Actions → New repository secret**.
2. Tạo Secret:
   - Name: `IOS_BASE_IPA_URL`
   - Value: Link tải trực tiếp file IPA gốc (hoặc file `Ljrui-OMP-iOS.ipa` làm nền).

---

## Bước 3: Chạy Build IPA trên GitHub Actions
1. Vào tab **Actions** trên GitHub → chọn **Build Ljrui-OMP iOS IPA** → bấm **Run workflow**.
2. Có thể bỏ trống `source_ipa_url` (tự dùng Secret `IOS_BASE_IPA_URL`), và điền `release_tag` (ví dụ `ios-v1.2.1`) nếu muốn tự đăng lên mục **Releases** cho người chơi tải.
3. Chờ ~1 phút → tải file **`Ljrui-OMP-iOS.ipa`** ở mục **Artifacts** (hoặc **Releases**).
   - File này cài ngay lên iPhone/iPad bằng **Sideloadly**, **AltStore**, **SideStore**, **ESign** hoặc **TrollStore**.

---

## Bước 4 (Tùy chọn): Tự động ký chứng chỉ Apple (`.p12` + `.mobileprovision`) trên macOS
Nếu bạn có chứng chỉ Apple Developer / chứng chỉ ký iOS (`.p12` + `.mobileprovision`) để người chơi cài trực tiếp (OTA/Ad-Hoc):
1. Chuyển 2 file sang Base64 trên PowerShell:
   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("cert.p12")) | Set-Clipboard
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("profile.mobileprovision")) | Set-Clipboard
   ```
2. Thêm 3 Secret trong **Settings → Secrets and variables → Actions**:
   - `IOS_P12_BASE64`: chuỗi Base64 của file `.p12`
   - `IOS_P12_PASSWORD`: mật khẩu file `.p12`
   - `IOS_MOBILEPROVISION_BASE64`: chuỗi Base64 của file `.mobileprovision`
3. Lần chạy workflow tiếp theo, job **`sign-ipa` (`macos-latest`)** sẽ tự kích hoạt và xuất thêm file **`Ljrui-OMP-iOS-signed.ipa`** đã ký hoàn chỉnh!
