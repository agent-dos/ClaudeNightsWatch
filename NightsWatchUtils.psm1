# NightsWatch Utilities Module
# Shared functions for Claude Nights Watch PowerShell scripts

function Write-Log {
    param(
        [string]$Message,
        [string]$LogFile
    )

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $logMessage = "[$timestamp] $Message"

    Write-Host $logMessage
    if ($LogFile) {
        Add-Content -Path $LogFile -Value $logMessage
    }
}

function Write-ColorOutput {
    param(
        [string]$Message,
        [ValidateSet('Info', 'Error', 'Warning', 'Task', 'Success')]
        [string]$Type = 'Info'
    )

    $prefix = switch ($Type) {
        'Info'    { '[INFO]'; $color = 'Green' }
        'Error'   { '[ERROR]'; $color = 'Red' }
        'Warning' { '[WARNING]'; $color = 'Yellow' }
        'Task'    { '[TASK]'; $color = 'Blue' }
        'Success' { '✓'; $color = 'Green' }
    }

    Write-Host "$prefix " -ForegroundColor $color -NoNewline
    Write-Host $Message
}

function Get-UnixTimestamp {
    param(
        [DateTime]$DateTime = (Get-Date)
    )

    [long][DateTimeOffset]::new($DateTime).ToUnixTimeSeconds()
}

function ConvertFrom-UnixTimestamp {
    param(
        [long]$Timestamp
    )

    [DateTimeOffset]::FromUnixTimeSeconds($Timestamp).LocalDateTime
}

function Test-ProcessRunning {
    param(
        [int]$ProcessId
    )

    try {
        $process = Get-Process -Id $ProcessId -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

function Get-CcUsageCommand {
    $commands = @('ccusage', 'bunx', 'npx')

    foreach ($cmd in $commands) {
        if (Get-Command $cmd -ErrorAction SilentlyContinue) {
            switch ($cmd) {
                'ccusage' { return 'ccusage' }
                'bunx'    { return 'bunx ccusage' }
                'npx'     { return 'npx ccusage@latest' }
            }
        }
    }

    return $null
}

function Get-MinutesUntilReset {
    $ccusageCmd = Get-CcUsageCommand
    if (-not $ccusageCmd) {
        return 0
    }

    try {
        $args = $ccusageCmd.Split(' ')
        $exe = $args[0]
        $params = $args[1..($args.Length-1)] + @('blocks', '--json', '--active')

        $jsonOutput = & $exe $params 2>$null | Out-String

        if (-not $jsonOutput) {
            return 0
        }

        $data = $jsonOutput | ConvertFrom-Json
        $endTime = $data.endTime

        if (-not $endTime) {
            return 0
        }

        $endDateTime = [DateTime]::Parse($endTime).ToUniversalTime()
        $currentDateTime = [DateTime]::UtcNow
        $timeDiff = $endDateTime - $currentDateTime

        $remainingMinutes = [Math]::Floor($timeDiff.TotalMinutes)

        if ($remainingMinutes -gt 0) {
            return $remainingMinutes
        }

        return 0
    }
    catch {
        return 0
    }
}

function Get-NightsWatchDir {
    if ($env:CLAUDE_NIGHTS_WATCH_DIR) {
        return $env:CLAUDE_NIGHTS_WATCH_DIR
    }
    return (Get-Location).Path
}

Export-ModuleMember -Function *
