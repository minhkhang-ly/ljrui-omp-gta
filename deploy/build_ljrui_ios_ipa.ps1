<#
    Dong goi ban IPA v1.2.1 tuy bien toan dien cho server Ljrui-OMP Hard Roleplay
    - Base IPA: C:\Users\lymin\Downloads\resa-ios-1.2.1-0387e25927da.ipa
    - Khong can thiep binary hay license (tenant.lic / brand.rsbb giu nguyen).
    - Doi CFBundleDisplayName -> "Ljrui-OMP" & Viet hoa toan bo Info.plist + *.lproj/InfoPlist.strings
    - Thay toan bo AppIcon*.png, resa_emblem.png, resa_icon_master.png, resa_logo.png, logo.webp,
      resa_coast_loading.png va 5 anh nen home/splash bang bo anh Ljrui-OMP (tong mau Dark Navy & Gold)
    - Ap dung Theme mau Dark Navy + Gold Amber (#101521 / #FBBF24) giong Launcher PC vao mimgui/init.lua
    - Tich hop bang ma Tieng Viet UTF-8 + sua chat_log.lua sang UTF-8 + them khung go Chat Tieng Viet truc tiep
#>
param(
    [string]$SourceIpa = "C:\Users\lymin\Downloads\resa-ios-1.2.1-0387e25927da.ipa",
    [string]$OutputIpa = (Join-Path $PSScriptRoot "Ljrui-OMP-iOS.ipa"),
    [string]$LogoPath  = (Join-Path (Split-Path -Parent $PSScriptRoot) "launcher\Assets\logo.png"),
    [string]$BgPath    = (Join-Path (Split-Path -Parent $PSScriptRoot) "launcher\Assets\hero_bg.jpg")
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.Drawing

if (-not (Test-Path -LiteralPath $SourceIpa)) {
    throw "Khong tim thay file IPA goc: $SourceIpa"
}

Copy-Item -LiteralPath $SourceIpa -Destination $OutputIpa -Force
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Set-ZipTextEntry {
    param($Zip, [string]$EntryPath, [string]$Text)
    $old = $Zip.GetEntry($EntryPath)
    if ($old) { $old.Delete() }
    $entry = $Zip.CreateEntry($EntryPath, [System.IO.Compression.CompressionLevel]::Optimal)
    $stream = $entry.Open()
    try {
        $bytes = $utf8NoBom.GetBytes($Text)
        $stream.Write($bytes, 0, $bytes.Length)
    } finally {
        $stream.Dispose()
    }
}

function Set-ZipBytesEntry {
    param($Zip, [string]$EntryPath, [byte[]]$Bytes)
    $old = $Zip.GetEntry($EntryPath)
    if ($old) { $old.Delete() }
    $entry = $Zip.CreateEntry($EntryPath, [System.IO.Compression.CompressionLevel]::Optimal)
    $stream = $entry.Open()
    try {
        $stream.Write($Bytes, 0, $Bytes.Length)
    } finally {
        $stream.Dispose()
    }
}

function Convert-ImageToPngBytes {
    param(
        [string]$ImgPath,
        [int]$Width = 0,
        [int]$Height = 0,
        [int]$OverlayAlpha = 0,
        [int]$OverlayR = 16,
        [int]$OverlayG = 21,
        [int]$OverlayB = 33
    )
    $src = [System.Drawing.Image]::FromFile($ImgPath)
    try {
        $w = if ($Width -gt 0) { $Width } else { $src.Width }
        $h = if ($Height -gt 0) { $Height } else { $src.Height }
        $bmp = New-Object System.Drawing.Bitmap($w, $h)
        try {
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            try {
                $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $g.Clear([System.Drawing.Color]::FromArgb(255, 11, 15, 23))
                $g.DrawImage($src, 0, 0, $w, $h)
                if ($OverlayAlpha -gt 0) {
                    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($OverlayAlpha, $OverlayR, $OverlayG, $OverlayB))
                    try {
                        $g.FillRectangle($brush, 0, 0, $w, $h)
                    } finally {
                        $brush.Dispose()
                    }
                }
            } finally {
                $g.Dispose()
            }
            $ms = New-Object System.IO.MemoryStream
            try {
                $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
                return $ms.ToArray()
            } finally {
                $ms.Dispose()
            }
        } finally {
            $bmp.Dispose()
        }
    } finally {
        $src.Dispose()
    }
}

$zip = [System.IO.Compression.ZipFile]::Open($OutputIpa, [System.IO.Compression.ZipArchiveMode]::Update)
try {
    # 1. Cap nhat Info.plist & tat ca *.lproj/InfoPlist.strings -> Ljrui-OMP + Tieng Viet
    $plistEntry = $zip.GetEntry("Payload/ReSALauncher.app/Info.plist")
    $sr = New-Object System.IO.StreamReader($plistEntry.Open(), $utf8NoBom)
    $plistXml = $sr.ReadToEnd()
    $sr.Dispose()

    $plistXml = $plistXml -replace '<key>CFBundleDevelopmentRegion</key>\s*<string>[^<]*</string>', "<key>CFBundleDevelopmentRegion</key>`n`t<string>vi</string>"
    $plistXml = $plistXml -replace '<key>CFBundleDisplayName</key>\s*<string>[^<]*</string>', "<key>CFBundleDisplayName</key>`n`t<string>Ljrui-OMP</string>"
    $plistXml = $plistXml -replace '<key>NSMicrophoneUsageDescription</key>\s*<string>[^<]*</string>', "<key>NSMicrophoneUsageDescription</key>`n`t<string>Ljrui-OMP sử dụng micro cho tính năng đàm thoại (Voice Chat) trong máy chủ.</string>"
    $plistXml = $plistXml -replace '<key>NSPhotoLibraryUsageDescription</key>\s*<string>[^<]*</string>', "<key>NSPhotoLibraryUsageDescription</key>`n`t<string>Chọn hình ảnh từ thư viện để đặt làm hình nền Ljrui-OMP Launcher.</string>"
    $plistXml = $plistXml -replace '<key>NSPhotoLibraryAddUsageDescription</key>\s*<string>[^<]*</string>', "<key>NSPhotoLibraryAddUsageDescription</key>`n`t<string>Lưu ảnh chụp màn hình trong thành phố Ljrui-OMP vào Thư viện ảnh.</string>"
    Set-ZipTextEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Info.plist" -Text $plistXml

    $lprojEntries = @($zip.Entries | Where-Object { $_.FullName -like "Payload/ReSALauncher.app/*.lproj/InfoPlist.strings" })
    $vnStrings = @'
"CFBundleDisplayName" = "Ljrui-OMP";
"CFBundleName" = "Ljrui-OMP";
"NSMicrophoneUsageDescription" = "Ljrui-OMP sử dụng micro cho tính năng đàm thoại (Voice Chat) trong máy chủ.";
"NSPhotoLibraryUsageDescription" = "Chọn hình ảnh từ thư viện để đặt làm hình nền Ljrui-OMP Launcher.";
'@
    foreach ($le in $lprojEntries) {
        Set-ZipTextEntry -Zip $zip -EntryPath $le.FullName -Text $vnStrings
    }
    Write-Host "[1/7] Da doi ten Ljrui-OMP & Viet hoa Info.plist + $($lprojEntries.Count) goi ngon ngu (.lproj)" -ForegroundColor Cyan

    # 2. Thay tat ca AppIcon*.png, resa_emblem.png, resa_icon_master.png, resa_logo.png, logo.webp
    if (Test-Path -LiteralPath $LogoPath) {
        $iconEntries = @($zip.Entries | Where-Object { $_.FullName -like "Payload/ReSALauncher.app/AppIcon*.png" })
        foreach ($ic in $iconEntries) {
            $ms = New-Object System.IO.MemoryStream
            $s = $ic.Open()
            $s.CopyTo($ms)
            $s.Dispose()
            $ms.Position = 0
            $oldImg = [System.Drawing.Image]::FromStream($ms)
            $w = $oldImg.Width
            $h = $oldImg.Height
            $oldImg.Dispose()
            $ms.Dispose()

            $pngBytes = Convert-ImageToPngBytes -ImgPath $LogoPath -Width $w -Height $h
            Set-ZipBytesEntry -Zip $zip -EntryPath $ic.FullName -Bytes $pngBytes
        }

        $emblemBytes = Convert-ImageToPngBytes -ImgPath $LogoPath -Width 512 -Height 512
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/brand/resa_emblem.png" -Bytes $emblemBytes
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/brand/resa_icon_master.png" -Bytes $emblemBytes
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/brand/resa_logo.png" -Bytes $emblemBytes
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/logo.webp" -Bytes $emblemBytes
        Write-Host "[2/7] Da thay $($iconEntries.Count) AppIcon*.png + toan bo logo/emblem bang logo Ljrui-OMP" -ForegroundColor Cyan
    }

    # 3. Thay man hinh loading & 5 hinh nen Launcher (phu lop mau Dark Navy/Gold dong bo Launcher PC)
    if (Test-Path -LiteralPath $BgPath) {
        $bgLoading  = Convert-ImageToPngBytes -ImgPath $BgPath -OverlayAlpha 45 -OverlayR 16 -OverlayG 21 -OverlayB 33
        $bgCalm     = Convert-ImageToPngBytes -ImgPath $BgPath -OverlayAlpha 95 -OverlayR 11 -OverlayG 15 -OverlayB 25
        $bgHarbor   = Convert-ImageToPngBytes -ImgPath $BgPath -OverlayAlpha 75 -OverlayR 22 -OverlayG 18 -OverlayB 12
        $bgHood     = Convert-ImageToPngBytes -ImgPath $BgPath -OverlayAlpha 85 -OverlayR 14 -OverlayG 20 -OverlayB 34

        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/bg/resa_coast_loading.png" -Bytes $bgLoading
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/bg/home_calm.webp" -Bytes $bgCalm
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/bg/home_harbor.webp" -Bytes $bgHarbor
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/bg/home_hood.webp" -Bytes $bgHood
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/bg/splash_lowrider.webp" -Bytes $bgLoading
        Set-ZipBytesEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/bg/splash_neon.webp" -Bytes $bgHarbor
        Write-Host "[3/7] Da thay resa_coast_loading.png va 5 anh nen home/splash theo tong mau Ljrui-OMP" -ForegroundColor Cyan
    }

    # 4. Cap nhat news.json (Thay the hoan toan noi dung ReSA Multiplayer bang Ljrui-OMP)
    $newsJson = @'
{
  "version": 1,
  "entries": [
    {
      "id": "ljrui_welcome",
      "tab": "news",
      "title": "Chào mừng đến Ljrui-OMP Hard Roleplay",
      "date": "2026-11-30",
      "body": "Thành phố Los Santos Hard Roleplay — Nhập vai thực tế, sinh tồn đói khát, chấn thương nặng (PK), kinh tế, phương tiện & Faction.\n\n• Địa chỉ máy chủ: omp.ljrui.id.vn:7777 (Bỏ trống ô mật khẩu máy chủ)\n• Tên nhân vật bắt buộc chuẩn Ho_Ten (VD: Minh_Khang, Nguyen_Nam)\n• Hỗ trợ Tiếng Việt UTF-8 có dấu 100% trong Chat, CEF và Menu lệnh nhanh (/qc, /cmdbtn, /chatlog).",
      "image": null,
      "new": true
    },
    {
      "id": "ljrui_rules",
      "tab": "updates",
      "title": "Phím tắt & Lệnh thiết yếu trên Ljrui-OMP iOS",
      "date": "2026-11-30",
      "body": "• /qc — Mở bảng Lệnh Nhanh & Khung Chat Tiếng Việt có dấu\n• /cmdbtn — Bật/tắt & di chuyển các nút bấm nhanh trên màn hình\n• /dongco (Nổ/tắt máy) • /den (Đèn pha) • /khoaxe (Khóa xe) • /dayantoan\n• /tuido (Túi đồ) • /stats (Thông tin) • /cmnd • /nganhang • /911 • /socuu",
      "image": null,
      "new": true
    }
  ]
}
'@
    Set-ZipTextEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/news/news.json" -Text $newsJson
    Write-Host "[4/7] Da thay the news.json bang tin tuc & huong dan Ljrui-OMP" -ForegroundColor Cyan

    # 5. Tich hop bang ma Tieng Viet UTF-8 + Theme mau Dark Navy & Gold Amber (#101521 / #FBBF24) vao mimgui/init.lua
    $mimguiInitPath = "Payload/ReSALauncher.app/Frameworks/alloader.framework/al_loader/lib/mimgui/init.lua"
    $mimguiEntry = $zip.GetEntry($mimguiInitPath)
    if ($mimguiEntry) {
        $sr = New-Object System.IO.StreamReader($mimguiEntry.Open(), $utf8NoBom)
        $mimguiLua = $sr.ReadToEnd()
        $sr.Dispose()

        $vnGlyphsAndTheme = @'
    builder:AddRanges(imgui.GetIO().Fonts:GetGlyphRangesCyrillic())
    builder:AddRanges(imgui.GetIO().Fonts:GetGlyphRangesVietnamese())
    builder:AddText("ÀÁÂÃÈÉÊÌÍÒÓÔÕÙÚÝàáâãèéêìíòóôõùúýĂăĐđĨĩŨũƠơƯưẠạẢảẤấẦầẨẩẪẫẬậẮắẰằẲẳẴẵẶặẸẹẺẻẼẽẾếỀềỂểỄễỆệỈỉỊịỌọỎỏỐốỒồỔổỖỗỘộỚớỜờỞởỠỡỢợỤụỦủỨứỪừỬửỮữỰựỲỳỴỵỶỷỸỹ₫•—–")
'@
        $themeBlock = @'
    -- Ljrui-OMP Dark Navy & Gold Amber Theme (dong bo Launcher PC)
    local style = imgui.GetStyle()
    style.WindowRounding = 10.0
    style.FrameRounding = 7.0
    style.PopupRounding = 8.0
    style.ScrollbarRounding = 8.0
    style.GrabRounding = 6.0
    style.WindowBorderSize = 1.0
    style.FrameBorderSize = 1.0
    local colors = style.Colors
    colors[imgui.Col.WindowBg]             = imgui.ImVec4(0.06, 0.08, 0.13, 0.94) -- #101521
    colors[imgui.Col.ChildBg]              = imgui.ImVec4(0.04, 0.06, 0.10, 0.90) -- #0B0F17
    colors[imgui.Col.PopupBg]              = imgui.ImVec4(0.06, 0.08, 0.13, 0.96)
    colors[imgui.Col.Border]               = imgui.ImVec4(0.98, 0.75, 0.14, 0.35) -- #FBBF24
    colors[imgui.Col.FrameBg]              = imgui.ImVec4(0.09, 0.13, 0.20, 0.90) -- #172033
    colors[imgui.Col.FrameBgHovered]       = imgui.ImVec4(0.14, 0.19, 0.29, 0.95)
    colors[imgui.Col.FrameBgActive]        = imgui.ImVec4(0.18, 0.24, 0.36, 1.00)
    colors[imgui.Col.TitleBg]              = imgui.ImVec4(0.05, 0.07, 0.11, 0.98)
    colors[imgui.Col.TitleBgActive]        = imgui.ImVec4(0.08, 0.11, 0.18, 1.00)
    colors[imgui.Col.Button]               = imgui.ImVec4(0.96, 0.62, 0.04, 0.88) -- Amber Gold
    colors[imgui.Col.ButtonHovered]        = imgui.ImVec4(0.98, 0.75, 0.14, 0.98)
    colors[imgui.Col.ButtonActive]         = imgui.ImVec4(0.85, 0.47, 0.02, 1.00)
    colors[imgui.Col.Header]               = imgui.ImVec4(0.96, 0.62, 0.04, 0.45)
    colors[imgui.Col.HeaderHovered]        = imgui.ImVec4(0.98, 0.75, 0.14, 0.65)
    colors[imgui.Col.HeaderActive]         = imgui.ImVec4(0.98, 0.75, 0.14, 0.85)
    colors[imgui.Col.CheckMark]            = imgui.ImVec4(0.98, 0.75, 0.14, 1.00)
    colors[imgui.Col.SliderGrab]           = imgui.ImVec4(0.96, 0.62, 0.04, 0.90)
    colors[imgui.Col.SliderGrabActive]     = imgui.ImVec4(0.98, 0.75, 0.14, 1.00)
    colors[imgui.Col.Separator]            = imgui.ImVec4(0.98, 0.75, 0.14, 0.28)
'@
        if ($mimguiLua -notmatch 'GetGlyphRangesVietnamese') {
            $mimguiLua = $mimguiLua.Replace('    builder:AddRanges(imgui.GetIO().Fonts:GetGlyphRangesCyrillic())', $vnGlyphsAndTheme.TrimEnd())
        }
        if ($mimguiLua -notmatch 'Ljrui-OMP Dark Navy & Gold Amber Theme') {
            $mimguiLua = $mimguiLua.Replace('    -- invoke initializers', $themeBlock + "`n    -- invoke initializers")
        }
        Set-ZipTextEntry -Zip $zip -EntryPath $mimguiInitPath -Text $mimguiLua
    }
    Write-Host "[5/7] Da tich hop bang ma Tieng Viet UTF-8 & Theme mau Dark/Gold Ljrui-OMP vao mimgui" -ForegroundColor Cyan

    # 6. Xoa freecam.lua va cap nhat catalog.json (thay author ReSA -> Ljrui-OMP)
    $fcEntry = $zip.GetEntry("Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/freecam.lua")
    if ($fcEntry) { $fcEntry.Delete() }

    $catalogJson = @'
{
  "scripts": [
    {
      "file": "command_buttons.lua",
      "name": "Nút Bấm Nhanh Ljrui-OMP",
      "version": "1.2",
      "author": "Ljrui-OMP",
      "commands": ["/cmdbtn"],
      "summary": "Nút bấm cảm ứng trên màn hình (/dongco, /khoaxe, /den, /tuido). Gõ /cmdbtn để di chuyển hoặc thêm nút."
    },
    {
      "file": "quick_commands.lua",
      "name": "Menu Lệnh & Chat Tiếng Việt Ljrui-OMP",
      "version": "1.2",
      "author": "Ljrui-OMP",
      "commands": ["/qc"],
      "summary": "Bảng lệnh nhanh Hard Roleplay kèm ô gõ Chat Tiếng Việt UTF-8 có dấu (/qc)."
    },
    {
      "file": "chat_log.lua",
      "name": "Nhật Ký Chat Tiếng Việt",
      "version": "1.1",
      "author": "Ljrui-OMP",
      "commands": ["/chatlog", "/chatlog <từ khóa>"],
      "summary": "Xem lại, tìm kiếm lịch sử trò chuyện Tiếng Việt UTF-8 và gửi tin nhắn nhanh (/chatlog)."
    },
    {
      "file": "info_hud.lua",
      "name": "Thanh Trạng Thái Ljrui-OMP",
      "version": "1.1",
      "author": "Ljrui-OMP",
      "commands": ["/infohud"],
      "summary": "Hiển thị nhãn Ljrui-OMP, FPS, Ping, ID và thời gian ở góc dưới màn hình."
    },
    {
      "file": "info_window.lua",
      "name": "Thông Số Màn Hình",
      "version": "1.1",
      "author": "Ljrui-OMP",
      "commands": ["/adjinfow"],
      "summary": "Hiển thị FPS, Ping, ID dạng chữ viền tùy chỉnh vị trí (/adjinfow)."
    },
    {
      "file": "script_manager.lua",
      "name": "Trình Quản Lý Tiện Ích",
      "version": "1.3",
      "author": "Ljrui-OMP",
      "commands": ["/scripts"],
      "summary": "Quản lý và khởi động lại các tiện ích Lua của Ljrui-OMP (/scripts)."
    }
  ]
}
'@
    Set-ZipTextEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/catalog.json" -Text $catalogJson
    Write-Host "[6/7] Da go bo freecam.lua va cap nhat catalog.json mang thuong hieu Ljrui-OMP" -ForegroundColor Cyan

    # 7. Cap nhat cac script Lua: command_buttons.lua, quick_commands.lua (kem khung chat Tieng Viet UTF-8), chat_log.lua (UTF-8), info_hud.lua
    $cmdBtnEntry = $zip.GetEntry("Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/command_buttons.lua")
    $sr = New-Object System.IO.StreamReader($cmdBtnEntry.Open(), $utf8NoBom)
    $cmdBtnLua = $sr.ReadToEnd()
    $sr.Dispose()

    $oldDefaultBtns = @'
  cfg.buttons = {
    { name = "Engine", text = "/engine", x = 0.88, y = 0.38 },
    { name = "Lock", text = "/lock", x = 0.80, y = 0.38 },
  }
'@
    $newDefaultBtns = @'
  cfg.buttons = {
    { name = "Động Cơ", text = "/dongco", x = 0.88, y = 0.38 },
    { name = "Khóa Xe", text = "/khoaxe", x = 0.80, y = 0.38 },
    { name = "Đèn Xe", text = "/den", x = 0.72, y = 0.38 },
    { name = "Túi Đồ", text = "/tuido", x = 0.88, y = 0.28 },
  }
'@
    $cmdBtnLua = $cmdBtnLua.Replace('script_name("Command Buttons")', 'script_name("Nút Bấm Nhanh Ljrui-OMP")')
    $cmdBtnLua = $cmdBtnLua.Replace('script_author("ReSA")', 'script_author("Ljrui-OMP")')
    $cmdBtnLua = $cmdBtnLua.Replace('imgui.Begin("Command Buttons", menu)', 'imgui.Begin("Nút Bấm Nhanh Ljrui-OMP (/cmdbtn)", menu)')
    $cmdBtnLua = $cmdBtnLua.Replace($oldDefaultBtns, $newDefaultBtns)
    Set-ZipTextEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/command_buttons.lua" -Text $cmdBtnLua

    # quick_commands.lua: Tich hop khung go Chat Tieng Viet UTF-8 truc tiep + danh sach lenh Hard RP
    $qcLuaNew = @'
script_name("Menu Lệnh & Chat Tiếng Việt Ljrui-OMP")
script_author("Ljrui-OMP")
script_version("1.2")
script_description("Menu lệnh nhanh Hard Roleplay & khung gõ Chat Tiếng Việt UTF-8 có dấu. /qc")

local imgui = require "mimgui"
local ffi = require "ffi"
local jsoncfg = require "jsoncfg"

local cfg = jsoncfg.load({
  close_after_send = true,
  items = {
    { label = "Bật/Tắt Động Cơ (/dongco)", text = "/dongco" },
    { label = "Bật/Tắt Đèn Pha (/den)", text = "/den" },
    { label = "Khóa/Mở Cửa Xe (/khoaxe)", text = "/khoaxe" },
    { label = "Thắt Dây An Toàn (/dayantoan)", text = "/dayantoan" },
    { label = "Mở Túi Đồ (/tuido)", text = "/tuido" },
    { label = "Thông Tin Nhân Vật (/stats)", text = "/stats" },
    { label = "Xem CMND (/cmnd)", text = "/cmnd" },
    { label = "Gọi Cấp Cứu / Cảnh Sát (/911)", text = "/911" },
    { label = "Sơ Cứu Người Bị Thương (/socuu)", text = "/socuu" },
    { label = "Trợ Giúp (/help)", text = "/help" },
  },
}, "quick_commands")

local show = imgui.new.bool(false)
local editing = imgui.new.bool(false)
local close_after = imgui.new.bool(cfg.close_after_send)
local chat_input = imgui.new.char[256]()
local new_label = imgui.new.char[64]()
local new_text = imgui.new.char[256]()

local function save()
  cfg.close_after_send = close_after[0]
  jsoncfg.save(cfg, "quick_commands")
end

local function send(text)
  if text == nil or text == "" then return end
  if text:sub(1, 1) == "/" then
    sampProcessChatInput(text)
  else
    sampSendChat(text)
  end
end

imgui.OnInitialize(function()
  imgui.GetIO().IniFilename = nil
end)

imgui.OnFrame(function() return show[0] end, function()
  local sw, sh = getScreenResolution()
  local scale = AL_DPI_SCALE
  imgui.SetNextWindowPos(imgui.ImVec2(sw * 0.5, sh * 0.26), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0))
  imgui.SetNextWindowSize(imgui.ImVec2(340 * scale, 0), imgui.Cond.FirstUseEver)
  imgui.Begin("Ljrui-OMP • Lệnh Nhanh & Chat Tiếng Việt", show, imgui.WindowFlags.AlwaysAutoResize)

  -- Khung go Chat / Lenh Tieng Viet UTF-8 truc tiep (ho tro Telex/VNI tren ban phim iOS)
  imgui.TextColored(imgui.ImVec4(0.98, 0.75, 0.14, 1.0), "Chat / Lệnh Tiếng Việt (UTF-8):")
  imgui.PushItemWidth(235 * scale)
  local entered = imgui.InputTextWithHint("##vnchat", "Nhập chat hoặc /lệnh tiếng Việt...", chat_input, 256, imgui.InputTextFlags.EnterReturnsTrue)
  imgui.PopItemWidth()
  imgui.SameLine()
  if imgui.Button("Gửi", imgui.ImVec2(70 * scale, 0)) or entered then
    local msg = ffi.string(chat_input)
    if msg ~= "" then
      send(msg)
      chat_input[0] = 0
      if close_after[0] then
        show[0] = false
      end
    end
  end

  imgui.Separator()

  local remove
  for i, item in ipairs(cfg.items) do
    imgui.PushIDInt(i)
    if imgui.Button(item.label, imgui.ImVec2(editing[0] and 245 * scale or 312 * scale, 34 * scale)) then
      send(item.text)
      if close_after[0] then
        show[0] = false
      end
    end
    if editing[0] then
      imgui.SameLine()
      if imgui.Button("X", imgui.ImVec2(55 * scale, 34 * scale)) then
        remove = i
      end
      imgui.TextDisabled("%s", item.text)
    end
    imgui.PopID()
  end
  if remove then
    table.remove(cfg.items, remove)
    save()
  end

  imgui.Separator()
  imgui.Checkbox("Chỉnh sửa danh sách", editing)
  if editing[0] then
    imgui.InputTextWithHint("##label", "Tên nút hiển thị", new_label, 64)
    imgui.InputTextWithHint("##text", "/lệnh hoặc câu chat", new_text, 256)
    if imgui.Button("Thêm nút mới", imgui.ImVec2(-1, 0)) then
      local label, text = ffi.string(new_label), ffi.string(new_text)
      if text ~= "" then
        cfg.items[#cfg.items + 1] = { label = label ~= "" and label or text, text = text }
        new_label[0], new_text[0] = 0, 0
        save()
      end
    end
    if imgui.Checkbox("Tự đóng sau khi bấm", close_after) then
      save()
    end
  end
  imgui.End()
end)

function main()
  while not isSampAvailable() do
    wait(100)
  end
  sampAddChatMessage("{FBBF24}[Ljrui-OMP]{FFFFFF} Gõ {38BDF8}/qc{FFFFFF} mở Lệnh Nhanh & Chat Tiếng Việt | {38BDF8}/cmdbtn{FFFFFF} chỉnh nút màn hình.", -1)
  sampRegisterChatCommand("qc", function()
    show[0] = not show[0]
  end)
  wait(-1)
end
'@
    Set-ZipTextEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/quick_commands.lua" -Text $qcLuaNew

    # chat_log.lua: Sua encoding.default = "CP1251" -> "UTF-8" de khong lam hong chu Tieng Viet tu server Ljrui-OMP!
    $chatLogEntry = $zip.GetEntry("Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/chat_log.lua")
    $sr = New-Object System.IO.StreamReader($chatLogEntry.Open(), $utf8NoBom)
    $chatLogLua = $sr.ReadToEnd()
    $sr.Dispose()
    $chatLogLua = $chatLogLua.Replace('script_name("Chat Log")', 'script_name("Nhật Ký Chat Tiếng Việt")')
    $chatLogLua = $chatLogLua.Replace('script_author("ReSA")', 'script_author("Ljrui-OMP")')
    $chatLogLua = $chatLogLua.Replace('encoding.default = "CP1251"', 'encoding.default = "UTF-8"')
    $chatLogLua = $chatLogLua.Replace('imgui.Begin("Chat Log", show)', 'imgui.Begin("Ljrui-OMP • Nhật Ký Chat Tiếng Việt (/chatlog)", show)')
    $chatLogLua = $chatLogLua.Replace('"Search..."', '"Tìm kiếm nội dung chat..."')
    $chatLogLua = $chatLogLua.Replace('"Follow"', '"Tự cuộn"')
    $chatLogLua = $chatLogLua.Replace('"Clear"', '"Xóa"')
    Set-ZipTextEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/chat_log.lua" -Text $chatLogLua

    # info_hud.lua: Watermark Ljrui-OMP
    $hudEntry = $zip.GetEntry("Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/info_hud.lua")
    $sr = New-Object System.IO.StreamReader($hudEntry.Open(), $utf8NoBom)
    $hudLua = $sr.ReadToEnd()
    $sr.Dispose()
    $hudLua = $hudLua.Replace('script_author("ReSA")', 'script_author("Ljrui-OMP")')
    $hudLua = $hudLua.Replace('local parts = { string.format("FPS %d", fps) }', 'local parts = { "Ljrui-OMP", string.format("FPS %d", fps) }')
    Set-ZipTextEntry -Zip $zip -EntryPath "Payload/ReSALauncher.app/Frameworks/App.framework/flutter_assets/assets/al_scripts/info_hud.lua" -Text $hudLua

    Write-Host "[7/7] Da cap nhat command_buttons.lua, quick_commands.lua, chat_log.lua (UTF-8) va info_hud.lua" -ForegroundColor Cyan
} finally {
    $zip.Dispose()
}

$fi = Get-Item -LiteralPath $OutputIpa
Write-Host "`n[HOAN TAT] Da xuat file IPA v1.2.1 tuy bien: $($fi.FullName) ($([Math]::Round($fi.Length / 1MB, 2)) MB)" -ForegroundColor Green
