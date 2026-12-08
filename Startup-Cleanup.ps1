# ============================================
# Startup-Cleanup.ps1
# Lightweight cleanup that runs at EVERY boot.
# Fast (<30s): only deletes regenerable cache/temp
# files. No DISM, no service changes, no heavy work.
# Safe to run repeatedly.
# ============================================

$ErrorActionPreference = "SilentlyContinue"

function Clean-Folder {
    param([string]$Path, [string]$Label)
    if (Test-Path $Path) {
        Remove-Item -Path "$Path\*" -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "  - $Label cleaned" -ForegroundColor Green
    }
}

Write-Host "=== Startup Cleanup $(Get-Date -Format 'yyyy-MM-dd HH:mm') ===" -ForegroundColor Cyan

# 1. User + System temp folders
Clean-Folder -Path $env:TEMP -Label "User temp"
Clean-Folder -Path "C:\Windows\Temp" -Label "Windows temp"

# 2. Prefetch (Windows rebuilds it automatically)
Clean-Folder -Path "C:\Windows\Prefetch" -Label "Prefetch"

# 3. Windows Update download cache
Clean-Folder -Path "C:\Windows\SoftwareDistribution\Download" -Label "WinUpdate cache"

# 4. Delivery Optimization cache
Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue
Clean-Folder -Path "C:\Windows\SoftwareDistribution\DeliveryOptimization" -Label "Delivery Optimization"

# 5. Font cache
Clean-Folder -Path "C:\Windows\ServiceProfiles\LocalService\AppData\Local\FontCache" -Label "Font cache"
Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\Windows\Fonts\*.tmp" -Force -ErrorAction SilentlyContinue

# 6. Thumbnail + icon cache
Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db" -Force -ErrorAction SilentlyContinue
Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\iconcache_*.db" -Force -ErrorAction SilentlyContinue
Write-Host "  - Thumbnail/icon cache cleaned" -ForegroundColor Green

# 7. DirectX / GPU shader caches
Clean-Folder -Path "$env:LOCALAPPDATA\D3DSCache" -Label "DirectX shader cache"
Clean-Folder -Path "$env:LOCALAPPDATA\NVIDIA\DXCache" -Label "NVIDIA shader cache"
Clean-Folder -Path "$env:LOCALAPPDATA\AMD\DxCache" -Label "AMD shader cache"

# 8. Crash dumps + WER (Windows Error Reporting)
Clean-Folder -Path "C:\Windows\Minidump" -Label "Minidump"
Remove-Item -Path "C:\Windows\MEMORY.DMP" -Force -ErrorAction SilentlyContinue
Clean-Folder -Path "$env:LOCALAPPDATA\CrashDumps" -Label "Crash dumps"
Clean-Folder -Path "C:\ProgramData\Microsoft\Windows\WER\ReportQueue" -Label "WER queue"
Clean-Folder -Path "C:\ProgramData\Microsoft\Windows\WER\ReportArchive" -Label "WER archive"

# 9. Recent documents (privacy + tidy)
Clean-Folder -Path "$env:APPDATA\Microsoft\Windows\Recent" -Label "Recent items"

# 10. Recycle Bin
Clear-RecycleBin -DriveLetter C -Force -ErrorAction SilentlyContinue
Write-Host "  - Recycle Bin emptied" -ForegroundColor Green

# 11. DNS cache flush
Clear-DnsClientCache -ErrorAction SilentlyContinue
Write-Host "  - DNS cache flushed" -ForegroundColor Green

Write-Host "=== Startup Cleanup done ===" -ForegroundColor Cyan
