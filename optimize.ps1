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
