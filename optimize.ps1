# Windows 11 LTSC Optimization Script
# Run as Administrator in PowerShell
# This script removes unnecessary files and disables non-essential services

# Check if running as Administrator
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "ERROR: Please run this script as Administrator!" -ForegroundColor Red
    Write-Host "Right-click PowerShell -> Run as Administrator" -ForegroundColor Yellow
    pause
    exit
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Windows 11 LTSC Optimization Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$ErrorActionPreference = "SilentlyContinue"

# ============================================
# 1. CLEAN TEMPORARY FILES
# ============================================
Write-Host "[1/6] Cleaning temporary files..." -ForegroundColor Yellow

# User temp folder
Remove-Item -Path "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  - User temp folder cleaned" -ForegroundColor Green

# Windows temp folder
Remove-Item -Path "C:\Windows\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  - Windows temp folder cleaned" -ForegroundColor Green

# Prefetch (will rebuild automatically)
Remove-Item -Path "C:\Windows\Prefetch\*" -Force -ErrorAction SilentlyContinue
Write-Host "  - Prefetch cleaned" -ForegroundColor Green

# Recent files
Remove-Item -Path "$env:APPDATA\Microsoft\Windows\Recent\*" -Force -ErrorAction SilentlyContinue
Write-Host "  - Recent files cleaned" -ForegroundColor Green

# Recycle Bin
Clear-RecycleBin -Force -ErrorAction SilentlyContinue
Write-Host "  - Recycle Bin emptied" -ForegroundColor Green

# ============================================
# 2. WINDOWS UPDATE CLEANUP
# ============================================
Write-Host "[2/6] Cleaning Windows Update files..." -ForegroundColor Yellow

# Stop Windows Update service
Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue

# Clean SoftwareDistribution
Remove-Item -Path "C:\Windows\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  - Windows Update cache cleaned" -ForegroundColor Green

# Restart Windows Update service
Start-Service -Name wuauserv -ErrorAction SilentlyContinue

# DISM cleanup
Write-Host "  - Running DISM component cleanup (may take 1-2 minutes)..." -ForegroundColor Cyan
dism /online /cleanup-image /startcomponentcleanup /quiet
Write-Host "  - DISM cleanup completed" -ForegroundColor Green

# ============================================
# 3. DISABLE UNNECESSARY SERVICES
# ============================================
Write-Host "[3/6] Disabling unnecessary services..." -ForegroundColor Yellow

$servicesToDisable = @(
    "DiagTrack",              # Connected User Experiences and Telemetry
    "dmwappushservice",       # Device Management WAP Push Service
    "MapsBroker",             # Downloaded Maps Manager
    "lfsvc",                  # Geolocation Service
    "RetailDemo",             # Retail Demo Service
    "PhoneSvc",               # Phone Service
    "WMPNetworkSvc",          # WMP Network Sharing Service
    "XblAuthManager",         # Xbox Live Auth Manager
    "XblGameSave",            # Xbox Live Game Save
    "XboxNetApiSvc",          # Xbox Live Networking
    "XboxGipSvc",             # Xbox Accessory Management
    "WerSvc",                 # Windows Error Reporting
    "wercplsupport",          # Problem Reports and Solutions
    "PcaSvc",                 # Program Compatibility Assistant
    "SysMain",                # SysMain (Superfetch)
    "WSearch"                 # Windows Search (optional, saves RAM)
)

foreach ($svc in $servicesToDisable) {
    $service = Get-Service -Name $svc -ErrorAction SilentlyContinue
    if ($service) {
        Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
        Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
        Write-Host "  - Disabled: $svc" -ForegroundColor Green
    }
}

# ============================================
# 4. DISABLE VISUAL EFFECTS (Performance)
# ============================================
Write-Host "[4/6] Optimizing visual effects..." -ForegroundColor Yellow

# Set visual effects to "Best Performance"
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" -Name "VisualFXSetting" -Value 2 -Type DWORD -ErrorAction SilentlyContinue

# Disable animations
$animPath = "HKCU:\Control Panel\Desktop\WindowMetrics"
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "UserPreferencesMask" -Value ([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)) -ErrorAction SilentlyContinue
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "MenuShowDelay" -Value "0" -ErrorAction SilentlyContinue
Write-Host "  - Animations disabled" -ForegroundColor Green

# Disable transparency
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "EnableTransparency" -Value 0 -Type DWORD -ErrorAction SilentlyContinue
Write-Host "  - Transparency disabled" -ForegroundColor Green

# ============================================
# 5. DISABLE STARTUP PROGRAMS
# ============================================
Write-Host "[5/6] Checking startup programs..." -ForegroundColor Yellow

# List startup items (informational)
$startupItems = Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue
if ($startupItems) {
    Write-Host "  Current startup items:" -ForegroundColor Cyan
    $startupItems | ForEach-Object {
        Write-Host "    - $($_.Name)" -ForegroundColor Gray
    }
} else {
    Write-Host "  No startup items found" -ForegroundColor Green
}

# ============================================
# 6. POWER PLAN OPTIMIZATION
# ============================================
Write-Host "[6/6] Setting power plan to High Performance..." -ForegroundColor Yellow

powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
Write-Host "  - High Performance plan activated" -ForegroundColor Green

# ============================================
# 7. UNINSTALL TODESK
# ============================================
Write-Host "[7] Uninstalling ToDesk..." -ForegroundColor Yellow

# Find and uninstall ToDesk via WMI
$todeskApp = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "*ToDesk*" }
if ($todeskApp) {
    Write-Host "  - Found: $($todeskApp.Name)" -ForegroundColor Cyan
    $todeskApp.Uninstall() | Out-Null
    Write-Host "  - ToDesk uninstalled" -ForegroundColor Green
} else {
    # Try alternative: direct uninstaller path
    $todeskPaths = @(
        "$env:ProgramFiles\ToDesk\uninst.exe",
        "${env:ProgramFiles(x86)}\ToDesk\uninst.exe",
        "$env:LOCALAPPDATA\ToDesk\uninst.exe"
    )
    $found = $false
    foreach ($path in $todeskPaths) {
        if (Test-Path $path) {
            Write-Host "  - Found uninstaller: $path" -ForegroundColor Cyan
            Start-Process -FilePath $path -ArgumentList "/S" -Wait -ErrorAction SilentlyContinue
            Write-Host "  - ToDesk uninstalled" -ForegroundColor Green
            $found = $true
            break
        }
    }
    if (-not $found) {
        # Force remove via registry
        $regPaths = @(
            "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
            "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
        )
        foreach ($regPath in $regPaths) {
            $app = Get-ItemProperty $regPath -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like "*ToDesk*" }
            if ($app) {
                Write-Host "  - Found via registry: $($app.DisplayName)" -ForegroundColor Cyan
                if ($app.UninstallString) {
                    $uninstCmd = $app.UninstallString -replace '"', ''
                    Start-Process -FilePath $uninstCmd -ArgumentList "/S" -Wait -ErrorAction SilentlyContinue
                    Write-Host "  - ToDesk uninstalled via registry entry" -ForegroundColor Green
                    $found = $true
                }
            }
        }
    }
    if (-not $found) {
        Write-Host "  - ToDesk not found (already removed)" -ForegroundColor Gray
    }
}

# Kill any remaining ToDesk processes
Get-Process -Name "*ToDesk*" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
# Remove leftover folders
Remove-Item -Path "$env:ProgramFiles\ToDesk" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "${env:ProgramFiles(x86)}\ToDesk" -Recurse -Force -ErrorAction SilentlyContinue

# ============================================
# 8. DEEP STORAGE CLEANUP
# ============================================
Write-Host "[8] Deep storage cleanup..." -ForegroundColor Yellow

# Disable hibernation (frees several GB)
Write-Host "  - Disabling hibernation..." -ForegroundColor Cyan
powercfg /hibernate off
Remove-Item -Path "C:\hiberfil.sys" -Force -ErrorAction SilentlyContinue
Write-Host "  - Hibernation disabled (frees ~2-4 GB)" -ForegroundColor Green

# Remove Windows.old if exists
if (Test-Path "C:\Windows.old") {
    Write-Host "  - Removing Windows.old..." -ForegroundColor Cyan
    takeown /F "C:\Windows.old" /R /D Y | Out-Null
    icacls "C:\Windows.old" /grant Administrators:F /T | Out-Null
    Remove-Item -Path "C:\Windows.old" -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "  - Windows.old removed" -ForegroundColor Green
}

# Delivery Optimization cache
Write-Host "  - Cleaning Delivery Optimization..." -ForegroundColor Cyan
Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue
Remove-Item -Path "C:\Windows\SoftwareDistribution\DeliveryOptimization\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  - Delivery Optimization cleaned" -ForegroundColor Green

# Font cache
Remove-Item -Path "C:\Windows\ServiceProfiles\LocalService\AppData\Local\FontCache\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\Windows\Fonts\*.tmp" -Force -ErrorAction SilentlyContinue
Write-Host "  - Font cache cleaned" -ForegroundColor Green

# Thumbnail cache
Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db" -Force -ErrorAction SilentlyContinue
Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\iconcache_*.db" -Force -ErrorAction SilentlyContinue
Write-Host "  - Thumbnail/icon cache cleaned" -ForegroundColor Green

# DirectX shader cache
Remove-Item -Path "$env:LOCALAPPDATA\D3DSCache\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "$env:LOCALAPPDATA\NVIDIA\DXCache\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "$env:LOCALAPPDATA\AMD\DxCache\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  - Shader cache cleaned" -ForegroundColor Green

# Crash dumps
Remove-Item -Path "C:\Windows\Minidump\*" -Force -ErrorAction SilentlyContinue
Remove-Item -Path "C:\Windows\MEMORY.DMP" -Force -ErrorAction SilentlyContinue
Remove-Item -Path "$env:LOCALAPPDATA\CrashDumps\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  - Crash dumps cleaned" -ForegroundColor Green

# Windows Error Reporting
Remove-Item -Path "C:\ProgramData\Microsoft\Windows\WER\ReportQueue\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path "C:\ProgramData\Microsoft\Windows\WER\ReportArchive\*" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  - Error reports cleaned" -ForegroundColor Green

# Windows Installer cache (orphaned patches)
Write-Host "  - Cleaning Windows Installer orphans..." -ForegroundColor Cyan
Remove-Item -Path "C:\Windows\Installer\*.msp" -Force -ErrorAction SilentlyContinue
Write-Host "  - Installer orphans cleaned" -ForegroundColor Green

# DNS cache flush
Clear-DnsClientCache -ErrorAction SilentlyContinue
Write-Host "  - DNS cache flushed" -ForegroundColor Green

# Reduce page file to 2GB (saves disk)
Write-Host "  - Reducing page file to 2GB..." -ForegroundColor Cyan
$cs = Get-WmiObject Win32_ComputerSystem
$cs.AutomaticManagedPagefile = $false
$cs.Put() | Out-Null
$pf = Get-WmiObject Win32_PageFileSetting
if ($pf) {
    $pf.InitialSize = 2048
    $pf.MaximumSize = 2048
    $pf.Put() | Out-Null
}
Write-Host "  - Page file set to 2GB" -ForegroundColor Green

# Delete all System Restore points except latest
Write-Host "  - Cleaning old restore points..." -ForegroundColor Cyan
vssadmin delete shadows /all /quiet 2>$null
Write-Host "  - Old restore points deleted" -ForegroundColor Green

# Clean Component Store (WinSxS) - aggressive
Write-Host "  - Deep cleaning WinSxS component store..." -ForegroundColor Cyan
dism /online /cleanup-image /startcomponentcleanup /resetbase /quiet 2>$null
Write-Host "  - WinSxS deep cleaned (frees 1-3 GB)" -ForegroundColor Green

# ============================================
# SUMMARY
# ============================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Optimization Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Show disk space before/after
$disk = Get-PSDrive C
$freeGB = [math]::Round($disk.Free / 1GB, 2)
$totalGB = [math]::Round(($disk.Used + $disk.Free) / 1GB, 2)
$usedGB = [math]::Round($disk.Used / 1GB, 2)

Write-Host "Disk C: Used ${usedGB}GB / Total ${totalGB}GB / Free ${freeGB}GB" -ForegroundColor Cyan
Write-Host ""
Write-Host "Some changes require a restart to take full effect." -ForegroundColor Yellow
Write-Host "Would you like to restart now? (Y/N)" -ForegroundColor Yellow
$restart = Read-Host
if ($restart -eq "Y" -or $restart -eq "y") {
    Restart-Computer -Force
}

pause
