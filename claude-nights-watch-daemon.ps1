#Requires -Version 7.0

# Claude Nights Watch Daemon - Autonomous Task Execution
# PowerShell 7 version for Windows

param()

Import-Module "$PSScriptRoot\NightsWatchUtils.psm1" -Force

$script:TaskDir = if ($env:CLAUDE_NIGHTS_WATCH_DIR) { $env:CLAUDE_NIGHTS_WATCH_DIR } else { (Get-Location).Path }
$script:LogDir = Join-Path $TaskDir "logs"
$script:LogFile = Join-Path $LogDir "claude-nights-watch-daemon.log"
$script:PidFile = Join-Path $LogDir "claude-nights-watch-daemon.pid"
$script:LastActivityFile = Join-Path $env:USERPROFILE ".claude-last-activity"
$script:StartTimeFile = Join-Path $LogDir "claude-nights-watch-start-time"
$script:TaskFile = "task.md"
$script:RulesFile = "rules.md"

New-Item -ItemType Directory -Path $LogDir -Force | Out-Null

function Write-DaemonLog {
    param([string]$Message)
    Write-Log -Message $Message -LogFile $script:LogFile
}

function Invoke-Cleanup {
    Write-DaemonLog "Daemon shutting down..."
    if (Test-Path $script:PidFile) {
        Remove-Item $script:PidFile -Force
    }
    exit 0
}

Register-EngineEvent -SourceIdentifier PowerShell.Exiting -Action { Invoke-Cleanup } | Out-Null

function Test-StartTimeReached {
    if (-not (Test-Path $script:StartTimeFile)) {
        return $true
    }

    $startEpoch = Get-Content $script:StartTimeFile -Raw
    $currentEpoch = Get-UnixTimestamp

    return $currentEpoch -ge $startEpoch
}

function Get-TimeUntilStart {
    if (-not (Test-Path $script:StartTimeFile)) {
        return 0
    }

    $startEpoch = [long](Get-Content $script:StartTimeFile -Raw)
    $currentEpoch = Get-UnixTimestamp
    $diff = $startEpoch - $currentEpoch

    if ($diff -le 0) {
        return 0
    }

    return $diff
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
        Write-DaemonLog "Applied rules from $script:RulesFile"
    }

    if (Test-Path $taskPath) {
        $taskContent = Get-Content $taskPath -Raw
        $prompt += "TASK TO EXECUTE:`n`n"
        $prompt += $taskContent
        $prompt += "`n`n---END OF TASK---`n`n"
        $prompt += "Please read the above task, create a todo list from it, and then execute it step by step."
    }
    else {
        Write-DaemonLog "ERROR: Task file not found at $taskPath"
        return $null
    }

    return $prompt
}

function Invoke-TaskExecution {
    Write-DaemonLog "Starting task execution from $script:TaskFile..."

    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        Write-DaemonLog "ERROR: claude command not found"
        return $false
    }

    $taskPath = Join-Path $script:TaskDir $script:TaskFile
    if (-not (Test-Path $taskPath)) {
        Write-DaemonLog "ERROR: Task file not found at $taskPath"
        return $false
    }

    $fullPrompt = Get-TaskPrompt
    if (-not $fullPrompt) {
        return $false
    }

    Write-DaemonLog "Executing task with Claude (autonomous mode)..."

    Add-Content -Path $script:LogFile -Value ""
    Add-Content -Path $script:LogFile -Value "=== PROMPT SENT TO CLAUDE ==="
    Add-Content -Path $script:LogFile -Value $fullPrompt
    Add-Content -Path $script:LogFile -Value "=== END OF PROMPT ==="
    Add-Content -Path $script:LogFile -Value ""

    Write-DaemonLog "=== CLAUDE RESPONSE START ==="

    try {
        $fullPrompt | claude --dangerously-skip-permissions 2>&1 | Tee-Object -FilePath $script:LogFile -Append | Out-Null

        Write-DaemonLog "=== CLAUDE RESPONSE END ==="
        Write-DaemonLog "Task execution completed successfully"

        $timestamp = Get-UnixTimestamp
        Set-Content -Path $script:LastActivityFile -Value $timestamp

        return $true
    }
    catch {
        Write-DaemonLog "=== CLAUDE RESPONSE END ==="
        Write-DaemonLog "ERROR: Task execution failed - $($_.Exception.Message)"
        return $false
    }
}

function Get-SleepDuration {
    $minutesRemaining = Get-MinutesUntilReset

    if ($minutesRemaining -gt 0) {
        Write-Host "Time remaining: $minutesRemaining minutes" -ForegroundColor Gray

        if ($minutesRemaining -le 5) {
            return 30
        }
        elseif ($minutesRemaining -le 30) {
            return 120
        }
        else {
            return 600
        }
    }
    else {
        if (Test-Path $script:LastActivityFile) {
            $lastActivity = [long](Get-Content $script:LastActivityFile -Raw)
            $currentTime = Get-UnixTimestamp
            $timeDiff = $currentTime - $lastActivity
            $remaining = 18000 - $timeDiff

            if ($remaining -le 300) {
                return 30
            }
            elseif ($remaining -le 1800) {
                return 120
            }
            else {
                return 600
            }
        }
        else {
            return 300
        }
    }
}

function Start-DaemonLoop {
    if (Test-Path $script:PidFile) {
        $oldPid = Get-Content $script:PidFile -Raw
        if (Test-ProcessRunning -ProcessId $oldPid) {
            Write-Host "Daemon already running with PID $oldPid"
            exit 1
        }
        else {
            Write-DaemonLog "Removing stale PID file"
            Remove-Item $script:PidFile -Force
        }
    }

    $PID | Set-Content -Path $script:PidFile

    Write-DaemonLog "=== Claude Nights Watch Daemon Started ==="
    Write-DaemonLog "PID: $PID"
    Write-DaemonLog "Logs: $script:LogFile"
    Write-DaemonLog "Task directory: $script:TaskDir"

    $taskPath = Join-Path $script:TaskDir $script:TaskFile
    if (-not (Test-Path $taskPath)) {
        Write-DaemonLog "WARNING: Task file not found at $taskPath"
        Write-DaemonLog "Please create a task.md file with your tasks"
    }

    $rulesPath = Join-Path $script:TaskDir $script:RulesFile
    if (Test-Path $rulesPath) {
        Write-DaemonLog "Rules file found at $rulesPath"
    }
    else {
        Write-DaemonLog "No rules file found. Consider creating $script:RulesFile for safety constraints"
    }

    if (Test-Path $script:StartTimeFile) {
        $startEpoch = Get-Content $script:StartTimeFile -Raw
        $startTime = ConvertFrom-UnixTimestamp -Timestamp $startEpoch
        Write-DaemonLog "Start time configured: $startTime"
    }
    else {
        Write-DaemonLog "No start time set - will begin monitoring immediately"
    }

    if (-not (Get-CcUsageCommand)) {
        Write-DaemonLog "WARNING: ccusage not found. Using time-based checking."
        Write-DaemonLog "Install ccusage for more accurate timing: npm install -g ccusage"
    }

    while ($true) {
        if (-not (Test-StartTimeReached)) {
            $timeUntilStart = Get-TimeUntilStart
            $hours = [Math]::Floor($timeUntilStart / 3600)
            $minutes = [Math]::Floor(($timeUntilStart % 3600) / 60)
            $seconds = $timeUntilStart % 60

            if ($hours -gt 0) {
                Write-DaemonLog "Waiting for start time (${hours}h ${minutes}m remaining)..."
                Start-Sleep -Seconds 300
            }
            elseif ($minutes -gt 2) {
                Write-DaemonLog "Waiting for start time (${minutes}m ${seconds}s remaining)..."
                Start-Sleep -Seconds 60
            }
            elseif ($timeUntilStart -gt 10) {
                Write-DaemonLog "Waiting for start time (${minutes}m ${seconds}s remaining)..."
                Start-Sleep -Seconds 10
            }
            else {
                Write-DaemonLog "Waiting for start time (${seconds}s remaining)..."
                Start-Sleep -Seconds 2
            }
            continue
        }

        $activatedFile = "$script:StartTimeFile.activated"
        if ((Test-Path $script:StartTimeFile) -and (-not (Test-Path $activatedFile))) {
            Write-DaemonLog "✅ Start time reached! Beginning task execution monitoring..."
            New-Item -ItemType File -Path $activatedFile -Force | Out-Null
        }

        $minutesRemaining = Get-MinutesUntilReset
        $shouldExecute = $false

        if ($minutesRemaining -gt 0) {
            if ($minutesRemaining -le 2) {
                $shouldExecute = $true
                Write-DaemonLog "Reset imminent ($minutesRemaining minutes), preparing to execute task..."
            }
        }
        else {
            if (Test-Path $script:LastActivityFile) {
                $lastActivity = [long](Get-Content $script:LastActivityFile -Raw)
                $currentTime = Get-UnixTimestamp
                $timeDiff = $currentTime - $lastActivity

                if ($timeDiff -ge 18000) {
                    $shouldExecute = $true
                    Write-DaemonLog "5 hours elapsed since last activity, executing task..."
                }
            }
            else {
                $shouldExecute = $true
                Write-DaemonLog "No previous activity recorded, starting initial task execution..."
            }
        }

        if ($shouldExecute) {
            $taskPath = Join-Path $script:TaskDir $script:TaskFile
            if (-not (Test-Path $taskPath)) {
                Write-DaemonLog "ERROR: Cannot execute - task file not found at $taskPath"
                Write-DaemonLog "Waiting 5 minutes before next check..."
                Start-Sleep -Seconds 300
                continue
            }

            Start-Sleep -Seconds 60

            if (Invoke-TaskExecution) {
                Write-DaemonLog "Task execution completed!"
                Start-Sleep -Seconds 300
            }
            else {
                Write-DaemonLog "Task execution failed, will retry in 1 minute"
                Start-Sleep -Seconds 60
            }
        }

        $sleepDuration = Get-SleepDuration
        Write-DaemonLog "Next check in $([Math]::Floor($sleepDuration / 60)) minutes"

        Start-Sleep -Seconds $sleepDuration
    }
}

try {
    Start-DaemonLoop
}
finally {
    Invoke-Cleanup
}
