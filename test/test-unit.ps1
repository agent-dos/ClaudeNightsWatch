#Requires -Version 7.0

# Unit tests for NightsWatch utilities

Import-Module "$PSScriptRoot\..\NightsWatchUtils.psm1" -Force

Write-Host "=== Unit Tests ===" -ForegroundColor Cyan
Write-Host ""

# Test 1: Get-UnixTimestamp
Write-Host "Test 1: Get-UnixTimestamp" -ForegroundColor Yellow
$ts = Get-UnixTimestamp
Write-Host "  Current timestamp: $ts" -ForegroundColor Green
if ($ts -gt 0) {
    Write-Host "  ✓ PASS" -ForegroundColor Green
} else {
    Write-Host "  ✗ FAIL" -ForegroundColor Red
}
Write-Host ""

# Test 2: ConvertFrom-UnixTimestamp
Write-Host "Test 2: ConvertFrom-UnixTimestamp" -ForegroundColor Yellow
$dt = ConvertFrom-UnixTimestamp -Timestamp $ts
Write-Host "  Converted DateTime: $dt" -ForegroundColor Green
if ($dt -and $dt.Year -eq (Get-Date).Year) {
    Write-Host "  ✓ PASS" -ForegroundColor Green
} else {
    Write-Host "  ✗ FAIL" -ForegroundColor Red
}
Write-Host ""

# Test 3: Test-ProcessRunning
Write-Host "Test 3: Test-ProcessRunning" -ForegroundColor Yellow
$currentPid = $PID
$result = Test-ProcessRunning -ProcessId $currentPid
Write-Host "  Current process ($currentPid) running: $result" -ForegroundColor Green
if ($result -eq $true) {
    Write-Host "  ✓ PASS" -ForegroundColor Green
} else {
    Write-Host "  ✗ FAIL" -ForegroundColor Red
}
Write-Host ""

# Test 4: Get-CcUsageCommand
Write-Host "Test 4: Get-CcUsageCommand" -ForegroundColor Yellow
$ccusageCmd = Get-CcUsageCommand
if ($ccusageCmd) {
    Write-Host "  ccusage command found: $ccusageCmd" -ForegroundColor Green
    Write-Host "  ✓ PASS" -ForegroundColor Green
} else {
    Write-Host "  ccusage not found (this is OK if not installed)" -ForegroundColor Yellow
    Write-Host "  ⚠ SKIP" -ForegroundColor Yellow
}
Write-Host ""

# Test 5: Get-NightsWatchDir
Write-Host "Test 5: Get-NightsWatchDir" -ForegroundColor Yellow
$dir = Get-NightsWatchDir
Write-Host "  Nights Watch directory: $dir" -ForegroundColor Green
if (Test-Path $dir) {
    Write-Host "  ✓ PASS" -ForegroundColor Green
} else {
    Write-Host "  ✗ FAIL" -ForegroundColor Red
}
Write-Host ""

# Test 6: Write-ColorOutput
Write-Host "Test 6: Write-ColorOutput" -ForegroundColor Yellow
Write-ColorOutput "Info message" -Type Info
Write-ColorOutput "Success message" -Type Success
Write-ColorOutput "Warning message" -Type Warning
Write-ColorOutput "Error message" -Type Error
Write-ColorOutput "Task message" -Type Task
Write-Host "  ✓ PASS (visual check above)" -ForegroundColor Green
Write-Host ""

Write-Host "=== Unit Tests Complete ===" -ForegroundColor Cyan
