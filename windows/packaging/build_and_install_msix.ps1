param(
    [switch]$SkipFlutterBuild,
    [switch]$Install
)

$ErrorActionPreference = "Stop"

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$releaseDir = Join-Path $projectRoot "build\windows\x64\runner\Release"
$stageDir = Join-Path $projectRoot "build\windows\msix_stage"
$outMsix = Join-Path $projectRoot "build\windows\TopIsland_x64.msix"
$manifestSrc = Join-Path $PSScriptRoot "AppxManifest.xml"
$pngIconPath = Join-Path $PSScriptRoot "app_icon_256.png"

if (-not $SkipFlutterBuild) {
    Write-Host "Сборка Flutter Windows Release..."
    Push-Location $projectRoot
    & "C:\flutter\bin\flutter.bat" build windows --release
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) { throw "Ошибка сборки Flutter Release (код $code)" }
}

if (-not (Test-Path (Join-Path $releaseDir "top_island_flutter.exe"))) {
    throw "Не найден собранный top_island_flutter.exe в $releaseDir"
}

$sdkBin = "C:\Program Files (x86)\Windows Kits\10\bin"
$makeAppx = Get-ChildItem $sdkBin -Recurse -Filter "makeappx.exe" -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -like "*\x64\*" } | Select-Object -Last 1 -ExpandProperty FullName
$signTool = Get-ChildItem $sdkBin -Recurse -Filter "signtool.exe" -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -like "*\x64\*" } | Select-Object -Last 1 -ExpandProperty FullName

if (-not $makeAppx -or -not $signTool) {
    throw "Не найдены makeappx.exe или signtool.exe в Windows SDK"
}

if (Test-Path $stageDir) { Remove-Item $stageDir -Recurse -Force }
New-Item -ItemType Directory -Path $stageDir -Force | Out-Null
$assetsDir = Join-Path $stageDir "Assets"
New-Item -ItemType Directory -Path $assetsDir -Force | Out-Null

# Копируем релизные файлы приложения и манифест
Copy-Item (Join-Path $releaseDir "*") $stageDir -Recurse -Force
Copy-Item $manifestSrc (Join-Path $stageDir "AppxManifest.xml") -Force

# Генерируем обязательные PNG-тайлы MSIX из app_icon_256.png
Add-Type -AssemblyName System.Drawing
$srcBmp = [System.Drawing.Bitmap]::FromFile($pngIconPath)

function Save-ResizedTile([System.Drawing.Bitmap]$source, [int]$w, [int]$h, [string]$destPath) {
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)
    $side = [Math]::Min($w, $h)
    $x = [int](($w - $side) / 2)
    $y = [int](($h - $side) / 2)
    $g.DrawImage($source, $x, $y, $side, $side)
    $bmp.Save($destPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

Save-ResizedTile $srcBmp 50 50 (Join-Path $assetsDir "StoreLogo.png")
Save-ResizedTile $srcBmp 44 44 (Join-Path $assetsDir "Square44x44Logo.png")
Save-ResizedTile $srcBmp 150 150 (Join-Path $assetsDir "Square150x150Logo.png")
Save-ResizedTile $srcBmp 310 150 (Join-Path $assetsDir "Wide310x150Logo.png")
$srcBmp.Dispose()

if (Test-Path $outMsix) { Remove-Item $outMsix -Force }
& $makeAppx pack /d $stageDir /p $outMsix /o
if ($LASTEXITCODE -ne 0) { throw "makeappx завершился с ошибкой $LASTEXITCODE" }

# Создаём или находим локальный сертификат подписи CN=DoomHopes
$cert = Get-ChildItem Cert:\CurrentUser\My |
    Where-Object { $_.Subject -eq "CN=DoomHopes" -and $_.HasPrivateKey -and $_.NotAfter -gt (Get-Date) } |
    Select-Object -First 1

if (-not $cert) {
    $cert = New-SelfSignedCertificate `
        -Type Custom `
        -Subject "CN=DoomHopes" `
        -KeyUsage DigitalSignature `
        -FriendlyName "Top Island Local Signing" `
        -CertStoreLocation "Cert:\CurrentUser\My" `
        -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3", "2.5.29.19={text}")
}

$cerPath = Join-Path $projectRoot "build\windows\TopIsland_Local.cer"
Export-Certificate -Cert $cert -FilePath $cerPath -Force | Out-Null

# Подписываем MSIX-пакет
& $signTool sign /fd SHA256 /sha1 $cert.Thumbprint $outMsix
if ($LASTEXITCODE -ne 0) { throw "signtool завершился с ошибкой $LASTEXITCODE" }

Write-Host "MSIX собран и подписан: $outMsix"

if ($Install) {
    # Для доверия подписи при установке локального MSIX пробуем добавить сертификат в TrustedPeople
    try {
        Import-Certificate -FilePath $cerPath -CertStoreLocation "Cert:\CurrentUser\TrustedPeople" | Out-Null
    } catch {}
    try {
        Import-Certificate -FilePath $cerPath -CertStoreLocation "Cert:\LocalMachine\TrustedPeople" | Out-Null
    } catch {
        Write-Warning "Нет прав администратора для Cert:\LocalMachine\TrustedPeople — Add-AppxPackage может потребовать доверия сертификату $cerPath"
    }
    # Удаляем предыдущую локальную установку с той же версией, чтобы избежать 0x80073CFB
    Get-AppxPackage -Name "DoomHopes.TopIsland" -ErrorAction SilentlyContinue | Remove-AppxPackage -ErrorAction SilentlyContinue
    Add-AppxPackage -Path $outMsix -ForceUpdateFromAnyVersion
    Write-Host "MSIX-пакет DoomHopes.TopIsland установлен!"
}

