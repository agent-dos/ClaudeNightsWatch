#Requires -Version 7.0

# Claude Nights Watch Manager - Start, stop, and manage the task execution daemon
# PowerShell 7 version for Windows

param(
    [Parameter(Position = 0)]
    [ValidateSet('start', 'stop', 'restart', 'status', 'logs', 'task')]
    [string]$Command,

    [Parameter(Position = 1)]
    [string]$Option1,

    [Parameter(Position = 2)]
    [string]$Option2
)

Import-Module "$PSScriptRoot\NightsWatchUtils.psm1" -Force

$script:DaemonScript = Join-Path $PSScriptRoot "claude-nights-watch-daemon.ps1"
$script:TaskDir = if ($env:CLAUDE_NIGHTS_WATCH_DIR) { $env:CLAUDE_NIGHTS_WATCH_DIR } else { (Get-Location).Path }
$script:LogDir = Join-Path $script:TaskDir "logs"
$script:PidFile = Join-Path $script:LogDir "claude-nights-watch-daemon.pid"
$script:LogFile = Join-Path $script:LogDir "claude-nights-watch-daemon.log"
$script:StartTimeFile = Join-Path $script:LogDir "claude-nights-watch-start-time"
$script:TaskFile = "task.md"
$script:RulesFile = "rules.md"

function Start-Daemon {
    param(
        [string]$AtTime
    )

    if ($Option1 -eq '--at' -and $Option2) {
        $AtTime = $Option2
    }

    if ($AtTime) {
        try {
            if ($AtTime -match '^\d{2}:\d{2}$') {
                $today = Get-Date -Format 'yyyy-MM-dd'
                $AtTime = "$today $AtTime:00"
            }

            $startDateTime = [DateTime]::Parse($AtTime)
            $startEpoch = Get-UnixTimestamp -DateTime $startDateTime

            Set-Content -Path $script:StartTimeFile -Value $startEpoch
            Write-ColorOutput "Daemon will start monitoring at: $startDateTime" -Type Info
        }
        catch {
            Write-ColorOutput "Invalid time format. Use 'HH:MM' or 'yyyy-MM-dd HH:MM'" -Type Error
            return
        }
    }
    else {
        if (Test-Path $script:StartTimeFile) {
            Remove-Item $script:StartTimeFile -Force
        }
    }

    $taskPath = Join-Path $script:TaskDir $script:TaskFile
    if (-not (Test-Path $taskPath)) {
        Write-ColorOutput "Task file not found at $taskPath" -Type Warning
        Write-ColorOutput "Please create a task.md file with your tasks before starting the daemon" -Type Warning
        $response = Read-Host "Do you want to continue anyway? (y/n)"
        if ($response -notmatch '^[Yy]') {
            return
        }
    }

    if (Test-Path $script:PidFile) {
        $daemonPid = Get-Content $script:PidFile -Raw
        if (Test-ProcessRunning -ProcessId $daemonPid) {
            Write-ColorOutput "Daemon is already running with PID $daemonPid" -Type Error
            return
        }
    }

    Write-ColorOutput "Starting Claude Nights Watch daemon..." -Type Info
    Write-ColorOutput "Task directory: $script:TaskDir" -Type Info

    $env:CLAUDE_NIGHTS_WATCH_DIR = $script:TaskDir

    $processParams = @{
        FilePath = 'pwsh'
        ArgumentList = @('-NoProfile', '-File', $script:DaemonScript)
        WindowStyle = 'Hidden'
    }

    Start-Process @processParams

    for ($i = 1; $i -le 5; $i++) {
        Start-Sleep -Seconds 1
        if (Test-Path $script:PidFile) {
            $daemonPid = Get-Content $script:PidFile -Raw
            if (Test-ProcessRunning -ProcessId $daemonPid) {
                Write-ColorOutput "Daemon started successfully with PID $daemonPid" -Type Info

                if (Test-Path $script:StartTimeFile) {
                    $startEpoch = Get-Content $script:StartTimeFile -Raw
                    $startTime = ConvertFrom-UnixTimestamp -Timestamp $startEpoch
                    Write-ColorOutput "Will begin task execution at: $startTime" -Type Info
                }

                Write-ColorOutput "Logs: $script:LogFile" -Type Info

                if (Test-Path $taskPath) {
                    Write-Host ""
                    Write-ColorOutput "Task preview (first 5 lines):" -Type Task
                    Get-Content $taskPath -First 5 | ForEach-Object { Write-Host "  $_" }
                    Write-Host "  ..."
                }

                return
            }
        }

        if ($i -eq 5) {
            Write-ColorOutput "Failed to start daemon" -Type Error
            return
        }
    }
}

function Stop-Daemon {
    if (-not (Test-Path $script:PidFile)) {
        Write-ColorOutput "Daemon is not running (no PID file found)" -Type Warning
        return
    }

    $daemonPid = Get-Content $script:PidFile -Raw

    if (-not (Test-ProcessRunning -ProcessId $daemonPid)) {
        Write-ColorOutput "Daemon is not running (process $daemonPid not found)" -Type Warning
        Remove-Item $script:PidFile -Force
        return
    }

    Write-ColorOutput "Stopping daemon with PID $daemonPid..." -Type Info

    Stop-Process -Id $daemonPid -ErrorAction SilentlyContinue

    for ($i = 1; $i -le 10; $i++) {
        if (-not (Test-ProcessRunning -ProcessId $daemonPid)) {
            Write-ColorOutput "Daemon stopped successfully" -Type Info
            Remove-Item $script:PidFile -Force -ErrorAction SilentlyContinue
            return
        }
        Start-Sleep -Seconds 1
    }

    Write-ColorOutput "Daemon did not stop gracefully, forcing..." -Type Warning
    Stop-Process -Id $daemonPid -Force -ErrorAction SilentlyContinue
    Remove-Item $script:PidFile -Force -ErrorAction SilentlyContinue
    Write-ColorOutput "Daemon stopped" -Type Info
}

function Get-DaemonStatus {
    if (-not (Test-Path $script:PidFile)) {
        Write-ColorOutput "Daemon is not running" -Type Info
        return
    }

    $daemonPid = Get-Content $script:PidFile -Raw

    if (Test-ProcessRunning -ProcessId $daemonPid) {
        Write-ColorOutput "Daemon is running with PID $daemonPid" -Type Info

        if (Test-Path $script:StartTimeFile) {
            $startEpoch = [long](Get-Content $script:StartTimeFile -Raw)
            $currentEpoch = Get-UnixTimestamp

            if ($currentEpoch -ge $startEpoch) {
                Write-ColorOutput "Status: ✅ ACTIVE - Task execution monitoring enabled" -Type Info
            }
            else {
                $timeUntilStart = $startEpoch - $currentEpoch
                $hours = [Math]::Floor($timeUntilStart / 3600)
                $minutes = [Math]::Floor(($timeUntilStart % 3600) / 60)
                Write-ColorOutput "Status: ⏰ WAITING - Will activate in ${hours}h ${minutes}m" -Type Info
                $startTime = ConvertFrom-UnixTimestamp -Timestamp $startEpoch
                Write-ColorOutput "Start time: $startTime" -Type Info
            }
        }
        else {
            Write-ColorOutput "Status: ✅ ACTIVE - Task execution monitoring enabled" -Type Info
        }

        Write-Host ""
        $taskPath = Join-Path $script:TaskDir $script:TaskFile
        if (Test-Path $taskPath) {
            $lineCount = (Get-Content $taskPath | Measure-Object -Line).Lines
            Write-ColorOutput "Task file: $taskPath ($lineCount lines)" -Type Task
        }
        else {
            Write-ColorOutput "Task file not found at $taskPath" -Type Warning
        }

        $rulesPath = Join-Path $script:TaskDir $script:RulesFile
        if (Test-Path $rulesPath) {
            $lineCount = (Get-Content $rulesPath | Measure-Object -Line).Lines
            Write-ColorOutput "Rules file: $rulesPath ($lineCount lines)" -Type Task
        }
        else {
            Write-ColorOutput "No rules file (consider creating $script:RulesFile for safety)" -Type Info
        }

        if (Test-Path $script:LogFile) {
            Write-Host ""
            Write-ColorOutput "Recent activity:" -Type Info
            Get-Content $script:LogFile -Tail 5 | ForEach-Object { Write-Host "  $_" }
        }

        $lastActivityFile = Join-Path $env:USERPROFILE ".claude-last-activity"
        if ((Test-Path $script:StartTimeFile) -and ($currentEpoch -ge $startEpoch)) {
            if (Test-Path $lastActivityFile) {
                $lastActivity = [long](Get-Content $lastActivityFile -Raw)
                $currentTime = Get-UnixTimestamp
                $timeDiff = $currentTime - $lastActivity
                $remaining = 18000 - $timeDiff

                if ($remaining -gt 0) {
                    $hours = [Math]::Floor($remaining / 3600)
                    $minutes = [Math]::Floor(($remaining % 3600) / 60)
                    Write-Host ""
                    Write-ColorOutput "Estimated time until next task execution: ${hours}h ${minutes}m" -Type Info
                }
            }
        }
    }
    else {
        Write-ColorOutput "Daemon is not running (process $daemonPid not found)" -Type Warning
        Remove-Item $script:PidFile -Force
    }
}

function Restart-Daemon {
    Write-ColorOutput "Restarting daemon..." -Type Info
    Stop-Daemon
    Start-Sleep -Seconds 2
    Start-Daemon -AtTime $Option2
}

function Show-Logs {
    param([string]$Follow)

    if ($Option1 -eq '-f') {
        $Follow = '-f'
    }

    if (-not (Test-Path $script:LogFile)) {
        Write-ColorOutput "No log file found" -Type Error
        return
    }

    if ($Follow -eq '-f') {
        Get-Content $script:LogFile -Wait -Tail 50
    }
    else {
        Get-Content $script:LogFile -Tail 50
    }
}

function Show-Task {
    $taskPath = Join-Path $script:TaskDir $script:TaskFile
    if (-not (Test-Path $taskPath)) {
        Write-ColorOutput "No task file found at $taskPath" -Type Error
        return
    }

    Write-Host ""
    Write-ColorOutput "Current task ($taskPath):" -Type Task
    Write-Host "============================================"
    Get-Content $taskPath
    Write-Host "============================================"

    $rulesPath = Join-Path $script:TaskDir $script:RulesFile
    if (Test-Path $rulesPath) {
        Write-Host ""
        Write-ColorOutput "Current rules ($rulesPath):" -Type Task
        Write-Host "============================================"
        Get-Content $rulesPath
        Write-Host "============================================"
    }
}

function Show-Usage {
    Write-Host "Claude Nights Watch - Autonomous Task Execution Daemon"
    Write-Host ""
    Write-Host "Usage: .\claude-nights-watch-manager.ps1 {start|stop|restart|status|logs|task} [options]"
    Write-Host ""
    Write-Host "Commands:"
    Write-Host "  start           - Start the daemon"
    Write-Host "  start --at TIME - Start daemon but begin monitoring at specified time"
    Write-Host "                    Examples: --at '09:00' or --at '2025-01-28 14:30'"
    Write-Host "  stop            - Stop the daemon"
    Write-Host "  restart         - Restart the daemon"
    Write-Host "  status          - Show daemon status"
    Write-Host "  logs            - Show recent logs (use 'logs -f' to follow)"
    Write-Host "  task            - Display current task and rules"
    Write-Host ""
    Write-Host "The daemon will:"
    Write-Host "  - Monitor your Claude usage blocks"
    Write-Host "  - Execute tasks from task.md when renewal is needed"
    Write-Host "  - Apply rules from rules.md for safe autonomous execution"
    Write-Host "  - Prevent gaps in your 5-hour usage windows"
    Write-Host ""
    Write-Host "Environment:"
    Write-Host "  CLAUDE_NIGHTS_WATCH_DIR - Set task directory (default: current dir)"
}

switch ($Command) {
    'start'   { Start-Daemon -AtTime $Option2 }
    'stop'    { Stop-Daemon }
    'restart' { Restart-Daemon }
    'status'  { Get-DaemonStatus }
    'logs'    { Show-Logs -Follow $Option1 }
    'task'    { Show-Task }
    default   { Show-Usage }
}
