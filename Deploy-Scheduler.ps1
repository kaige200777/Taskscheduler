<#
.SYNOPSIS
    Scheduler Deploy Script for Windows
.DESCRIPTION
    Automatically deploy scheduler to Android device using ADB
    Version: 1.0
    Date: 2026-01-15
.NOTES
    Requires ADB installed and added to system PATH
    Requires Android device connected with USB debugging enabled
#>

# Set console color
$Host.UI.RawUI.ForegroundColor = "Green"

Write-Host "========================================" -ForegroundColor Green
Write-Host "      Scheduler Deploy Tool      " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host

# 1. Check ADB availability
Write-Host "[1/5] Checking ADB availability..." -ForegroundColor Cyan
$adbVersion = & adb version 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: ADB not found. Please install ADB and add to PATH." -ForegroundColor Red
    Write-Host "Press any key to exit..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}
Write-Host "[OK] ADB ready" -ForegroundColor Green

# 2. Check device connection
Write-Host "[2/5] Checking device connection..." -ForegroundColor Cyan
$devices = & adb devices 2>&1
if (-not ($devices -match "device")) {
    Write-Host "Error: No device connected. Please enable USB debugging." -ForegroundColor Red
    Write-Host "Press any key to exit..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}
Write-Host "[OK] Device connected" -ForegroundColor Green

# 3. Push files to device
Write-Host "[3/5] Pushing files to device..." -ForegroundColor Cyan

Write-Host "Pushing scheduler.sh..." -ForegroundColor Cyan
& adb push "scheduler.sh" "/sdcard/trae/" 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to push scheduler.sh" -ForegroundColor Red
    Write-Host "Press any key to exit..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

Write-Host "Pushing scheduler.conf..." -ForegroundColor Cyan
& adb push "scheduler.conf" "/sdcard/trae/" 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to push scheduler.conf" -ForegroundColor Red
    Write-Host "Press any key to exit..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}
Write-Host "[OK] Files pushed successfully" -ForegroundColor Green

# 4. Clean old processes and PID file
Write-Host "[4/5] Cleaning old processes..." -ForegroundColor Cyan
& adb shell "killall sh 2>/dev/null" 2>&1 | Out-Null
Write-Host "Cleaning old PID file..." -ForegroundColor Cyan
& adb shell "rm -f /sdcard/trae/scheduler.pid" 2>&1 | Out-Null
Write-Host "[OK] Cleanup completed" -ForegroundColor Green

# 5. Start new scheduler
Write-Host "[5/5] Starting new scheduler..." -ForegroundColor Cyan
& adb shell "nohup sh /sdcard/trae/scheduler.sh > /dev/null 2>&1 &" 2>&1 | Out-Null
Write-Host "[OK] Scheduler started" -ForegroundColor Green

# 6. Check and display process status
Write-Host "Checking scheduler process..." -ForegroundColor Cyan
& adb shell "ps -A -o pid,args | grep scheduler.sh"

# 6. Show deployment result
Write-Host
Write-Host "========================================" -ForegroundColor Green
Write-Host "        Deployment Completed!        " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "Deploy Time: $(Get-Date)" -ForegroundColor Green
Write-Host "Deployed Files:" -ForegroundColor Green
Write-Host "  - scheduler.sh" -ForegroundColor Green
Write-Host "  - scheduler.conf" -ForegroundColor Green
Write-Host "Deploy Path: /sdcard/trae/" -ForegroundColor Green
Write-Host "Start Method: nohup background" -ForegroundColor Green
Write-Host
Write-Host "Verify Methods:" -ForegroundColor Green
Write-Host "  1. View logs: adb shell tail -f /sdcard/trae/scheduler.log" -ForegroundColor Green
Write-Host "  2. Check process: adb shell ps -A -o pid,args | grep scheduler.sh" -ForegroundColor Green
Write-Host
Write-Host "Press any key to exit..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# Reset console color
$Host.UI.RawUI.ForegroundColor = "Gray"
