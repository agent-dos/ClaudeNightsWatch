#Requires -Version 7.0

# Test script to execute task immediately without waiting for renewal window
# PowerShell 7 version

param()

$script:TaskDir = if ($env:CLAUDE_NIGHTS_WATCH_DIR) { $env:CLAUDE_NIGHTS_WATCH_DIR } else { (Get-Location).Path }
$script:LogDir = Join-Path $script:TaskDir "logs"
$script:LogFile = Join-Path $script:LogDir "claude-nights-watch-test.log"
$script:TaskFile = if ($env:TASK_FILE) { $env:TASK_FILE } else { "task.md" }
$script:RulesFile = if ($env:RULES_FILE) { $env:RULES_FILE } else { "rules.md" }

New-Item -ItemType Directory -Path $script:LogDir -Force | Out-Null

function Write-TestLog {
    param([string]$Message)

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $logMessage = "[$timestamp] $Message"

    Write-Host $logMessage
    Add-Content -Path $script:LogFile -Value $logMessage
}

function Get-TaskPrompt {
    $prompt = ""
    $rulesPath = Join-Path $script:TaskDir $script:RulesFile
    $taskPath = Join-Path $script:TaskDir $script:TaskFile

    if (Test-Path $rulesPath) {
        $rulesContent = Get-Content $rulesPath -Raw
        $prompt += "IMPORTANT RULES TO FOLLOW:`n`n"
        $prompt += $rulesContent
        $prompt += "`n`n---END OF RULES---`n`n"
        Write-TestLog "Applied rules from $script:RulesFile"
    }

    if (Test-Path $taskPath) {
        $taskContent = Get-Content $taskPath -Raw
        $prompt += "TASK TO EXECUTE:`n`n"
        $prompt += $taskContent
        $prompt += "`n`n---END OF TASK---`n`n"
        $prompt += "Please read the above task, create a todo list from it, and then execute it step by step."
    }
    else {
        Write-TestLog "ERROR: Task file not found at $taskPath"
        return $null
    }

    return $prompt
}

function Start-TestExecution {
    Write-TestLog "=== Claude Nights Watch Test Execution Started ==="
    Write-TestLog "Task directory: $script:TaskDir"
    Write-TestLog "Log file: $script:LogFile"

    $taskPath = Join-Path $script:TaskDir $script:TaskFile
    if (-not (Test-Path $taskPath)) {
        Write-TestLog "ERROR: Task file not found at $taskPath"
        exit 1
    }

    $rulesPath = Join-Path $script:TaskDir $script:RulesFile
    if (Test-Path $rulesPath) {
        Write-TestLog "Rules file found at $rulesPath"
    }
    else {
        Write-TestLog "No rules file found. Consider creating $script:RulesFile for safety constraints"
    }

    Write-TestLog "Preparing task prompt..."
    $fullPrompt = Get-TaskPrompt
    if (-not $fullPrompt) {
        exit 1
    }

    $lineCount = ($fullPrompt -split "`n").Count
    Write-TestLog "Task prompt prepared ($lineCount lines)"

    Write-Host ""
    Write-Host "=== PROMPT PREVIEW ===" -ForegroundColor Cyan
    ($fullPrompt -split "`n" | Select-Object -First 20) -join "`n" | Write-Host
    Write-Host "..." -ForegroundColor Gray
    Write-Host "=== END PREVIEW ===" -ForegroundColor Cyan
    Write-Host ""

    $response = Read-Host "Execute this task with Claude? (y/n)"
    if ($response -notmatch '^[Yy]') {
        Write-TestLog "Execution cancelled by user"
        exit 0
    }

    Write-TestLog "Executing task with Claude (autonomous mode)..."

    Add-Content -Path $script:LogFile -Value ""
    Add-Content -Path $script:LogFile -Value "=== PROMPT SENT TO CLAUDE ==="
    Add-Content -Path $script:LogFile -Value $fullPrompt
    Add-Content -Path $script:LogFile -Value "=== END OF PROMPT ==="
    Add-Content -Path $script:LogFile -Value ""

    Write-TestLog "=== CLAUDE RESPONSE START ==="

    try {
        $fullPrompt | claude --dangerously-skip-permissions 2>&1 | Tee-Object -FilePath $script:LogFile -Append

        Write-TestLog "=== CLAUDE RESPONSE END ==="
        Write-TestLog "Task execution completed successfully"
    }
    catch {
        Write-TestLog "=== CLAUDE RESPONSE END ==="
        Write-TestLog "ERROR: Task execution failed - $($_.Exception.Message)"
    }

    Write-TestLog "=== Test Execution Completed ==="
    Write-Host ""
    Write-Host "Full log saved to: $script:LogFile" -ForegroundColor Green
}

Start-TestExecution
