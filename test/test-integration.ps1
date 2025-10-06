#Requires -Version 7.0

# Integration tests for Claude Nights Watch PowerShell scripts
# Tests functionality without consuming Claude usage

param()

Write-Host "=== Integration Tests ===" -ForegroundColor Cyan
Write-Host ""

$script:TestDir = $PSScriptRoot
$script:MainDir = Split-Path $script:TestDir -Parent
$script:PassCount = 0
$script:FailCount = 0

function Test-Feature {
    param(
        [string]$Name,
        [scriptblock]$Test
    )

    Write-Host "Test: $Name" -ForegroundColor Yellow
    try {
        $result = & $Test
        if ($result) {
            Write-Host "  ✓ PASS" -ForegroundColor Green
            $script:PassCount++
        } else {
            Write-Host "  ✗ FAIL" -ForegroundColor Red
            $script:FailCount++
        }
    } catch {
        Write-Host "  ✗ FAIL - $($_.Exception.Message)" -ForegroundColor Red
        $script:FailCount++
    }
    Write-Host ""
}

Set-Location $script:MainDir

# Test 1: Module exists and loads
Test-Feature "Module NightsWatchUtils.psm1 exists and loads" {
    $modulePath = Join-Path $script:MainDir "NightsWatchUtils.psm1"
    if (Test-Path $modulePath) {
        Import-Module $modulePath -Force -ErrorAction Stop
        return $true
    }
    return $false
}

# Test 2: Daemon script exists and is valid
Test-Feature "Daemon script exists and is syntactically valid" {
    $daemonPath = Join-Path $script:MainDir "claude-nights-watch-daemon.ps1"
    if (Test-Path $daemonPath) {
        $null = Get-Command $daemonPath -ErrorAction Stop
        return $true
    }
    return $false
}

# Test 3: Manager script exists and is valid
Test-Feature "Manager script exists and is syntactically valid" {
    $managerPath = Join-Path $script:MainDir "claude-nights-watch-manager.ps1"
    if (Test-Path $managerPath) {
        $null = Get-Command $managerPath -ErrorAction Stop
        return $true
    }
    return $false
}

# Test 4: Setup script exists and is valid
Test-Feature "Setup script exists and is syntactically valid" {
    $setupPath = Join-Path $script:MainDir "setup-nights-watch.ps1"
    if (Test-Path $setupPath) {
        $null = Get-Command $setupPath -ErrorAction Stop
        return $true
    }
    return $false
}

# Test 5: View logs script exists and is valid
Test-Feature "View logs script exists and is syntactically valid" {
    $viewLogsPath = Join-Path $script:MainDir "view-logs.ps1"
    if (Test-Path $viewLogsPath) {
        $null = Get-Command $viewLogsPath -ErrorAction Stop
        return $true
    }
    return $false
}

# Test 6: Test scripts exist
Test-Feature "Test scripts exist" {
    $testImmediatePath = Join-Path $script:TestDir "test-immediate-execution.ps1"
    $testSimplePath = Join-Path $script:TestDir "test-simple.ps1"
    return (Test-Path $testImmediatePath) -and (Test-Path $testSimplePath)
}

# Test 7: Manager help command runs without errors
Test-Feature "Manager help command runs without errors" {
    try {
        $null = & (Join-Path $script:MainDir "claude-nights-watch-manager.ps1") 2>&1
        return $true
    } catch {
        return $false
    }
}

# Test 8: Manager status command runs without errors
Test-Feature "Manager status command runs without errors" {
    try {
        $null = & (Join-Path $script:MainDir "claude-nights-watch-manager.ps1") status 2>&1
        return $true
    } catch {
        return $false
    }
}

# Test 9: Logs directory can be created
Test-Feature "Logs directory can be created" {
    $logsDir = Join-Path $script:MainDir "logs"
    New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
    return Test-Path $logsDir
}

# Test 10: Task file creation
Test-Feature "Can create and read task file" {
    $taskFile = Join-Path $script:MainDir "test-temp-task.md"
    "# Test Task" | Set-Content $taskFile
    $content = Get-Content $taskFile -Raw
    Remove-Item $taskFile -Force
    return $content -match "Test Task"
}

# Test 11: Rules file creation
Test-Feature "Can create and read rules file" {
    $rulesFile = Join-Path $script:MainDir "test-temp-rules.md"
    "# Test Rules" | Set-Content $rulesFile
    $content = Get-Content $rulesFile -Raw
    Remove-Item $rulesFile -Force
    return $content -match "Test Rules"
}

# Test 12: PID file operations
Test-Feature "Can create and read PID file" {
    $logsDir = Join-Path $script:MainDir "logs"
    $pidFile = Join-Path $logsDir "test-temp.pid"
    $PID | Set-Content $pidFile
    $readPid = (Get-Content $pidFile -Raw).Trim()
    Remove-Item $pidFile -Force
    return $readPid -eq $PID.ToString()
}

# Test 13: Timestamp operations
Test-Feature "Unix timestamp conversion works" {
    Import-Module (Join-Path $script:MainDir "NightsWatchUtils.psm1") -Force
    $ts = Get-UnixTimestamp
    $dt = ConvertFrom-UnixTimestamp -Timestamp $ts
    return ($ts -gt 0) -and ($dt.Year -eq (Get-Date).Year)
}

# Test 14: Process checking
Test-Feature "Process checking works" {
    Import-Module (Join-Path $script:MainDir "NightsWatchUtils.psm1") -Force
    $result = Test-ProcessRunning -ProcessId $PID
    return $result -eq $true
}

# Test 15: Test task and rules files exist
Test-Feature "Test task and rules files exist" {
    $testTask = Join-Path $script:TestDir "test-task-simple.md"
    $testRules = Join-Path $script:TestDir "test-rules-simple.md"
    return (Test-Path $testTask) -and (Test-Path $testRules)
}

# Summary
Write-Host "=== Test Summary ===" -ForegroundColor Cyan
Write-Host "Passed: $script:PassCount" -ForegroundColor Green
Write-Host "Failed: $script:FailCount" -ForegroundColor Red
Write-Host ""

if ($script:FailCount -eq 0) {
    Write-Host "All tests passed! ✓" -ForegroundColor Green
    exit 0
} else {
    Write-Host "Some tests failed! ✗" -ForegroundColor Red
    exit 1
}
