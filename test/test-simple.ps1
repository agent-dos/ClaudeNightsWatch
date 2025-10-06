#Requires -Version 7.0

# Simple test to verify basic functionality
# PowerShell 7 version

param()

Write-Host "=== Claude Nights Watch Simple Test ===" -ForegroundColor Cyan
Write-Host ""

# Set paths
$script:TestDir = $PSScriptRoot
$script:MainDir = Split-Path $script:TestDir -Parent
$env:CLAUDE_NIGHTS_WATCH_DIR = $script:MainDir

$taskFile = "test-task-simple.md"
$rulesFile = "test-rules-simple.md"

# Temporarily use test files
Set-Location $script:MainDir

if (Test-Path "task.md") {
    Move-Item "task.md" "task.md.bak" -Force
}
if (Test-Path "rules.md") {
    Move-Item "rules.md" "rules.md.bak" -Force
}

Copy-Item (Join-Path "test" $taskFile) "task.md"
Copy-Item (Join-Path "test" $rulesFile) "rules.md"

Write-Host "Test files prepared:" -ForegroundColor Green
Write-Host "- Task: $taskFile"
Write-Host "- Rules: $rulesFile"
Write-Host ""

# Run the test
Write-Host "Running test execution..." -ForegroundColor Yellow
& (Join-Path "test" "test-immediate-execution.ps1")

# Restore original files
if (Test-Path "task.md.bak") {
    Move-Item "task.md.bak" "task.md" -Force
}
if (Test-Path "rules.md.bak") {
    Move-Item "rules.md.bak" "rules.md" -Force
}

Write-Host ""
Write-Host "=== Test Complete ===" -ForegroundColor Cyan
Write-Host "Check the log file: $(Join-Path $script:MainDir 'logs\claude-nights-watch-test.log')" -ForegroundColor Green
Write-Host "Check if test-output.txt was created" -ForegroundColor Green
