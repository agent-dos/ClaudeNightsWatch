#Requires -Version 7.0

# Claude Nights Watch Log Viewer
# PowerShell 7 version for Windows

param()

$script:TaskDir = if ($env:CLAUDE_NIGHTS_WATCH_DIR) { $env:CLAUDE_NIGHTS_WATCH_DIR } else { (Get-Location).Path }
$script:LogDir = Join-Path $script:TaskDir "logs"

function Show-Menu {
    Write-Host "=== Claude Nights Watch Logs ===" -ForegroundColor Blue
    Write-Host ""
    Write-Host "Available log files:"
    Write-Host ""

    if (Test-Path $script:LogDir) {
        $logFiles = Get-ChildItem -Path $script:LogDir -Filter "*.log" -ErrorAction SilentlyContinue

        if ($logFiles) {
            $i = 1
            foreach ($log in $logFiles) {
                $size = "{0:N2} KB" -f ($log.Length / 1KB)
                $lines = (Get-Content $log.FullName | Measure-Object -Line).Lines
                Write-Host "  $i) $($log.Name) ($size, $lines lines)"
                $i++
            }
        }
        else {
            Write-Host "  No logs found in $script:LogDir"
            exit 1
        }
    }
    else {
        Write-Host "  No logs found in $script:LogDir"
        exit 1
    }

    Write-Host ""
    Write-Host "Options:"
    Write-Host "  f) Follow latest log (tail -f)"
    Write-Host "  a) Show all logs concatenated"
    Write-Host "  p) Show only prompts sent to Claude"
    Write-Host "  r) Show only Claude responses"
    Write-Host "  e) Show only errors"
    Write-Host "  q) Quit"
    Write-Host ""
}

function Show-LogContent {
    param(
        [string]$LogFile,
        [ValidateSet('full', 'tail', 'follow', 'prompts', 'responses', 'errors')]
        [string]$Mode
    )

    switch ($Mode) {
        'full' {
            Get-Content $LogFile | Out-Host -Paging
        }
        'tail' {
            Get-Content $LogFile -Tail 50
        }
        'follow' {
            Get-Content $LogFile -Wait -Tail 50
        }
        'prompts' {
            $content = Get-Content $LogFile -Raw
            $pattern = '(?s)=== PROMPT SENT TO CLAUDE ===.*?=== END OF PROMPT ==='
            if ($content -match $pattern) {
                [regex]::Matches($content, $pattern) | ForEach-Object { $_.Value } | Out-Host -Paging
            }
        }
        'responses' {
            $content = Get-Content $LogFile -Raw
            $pattern = '(?s)=== CLAUDE RESPONSE START ===.*?=== CLAUDE RESPONSE END ==='
            if ($content -match $pattern) {
                [regex]::Matches($content, $pattern) | ForEach-Object { $_.Value } | Out-Host -Paging
            }
        }
        'errors' {
            Select-String -Path $LogFile -Pattern "(ERROR|FAILED|Failed)" | Out-Host -Paging
        }
    }
}

function Start-LogViewer {
    while ($true) {
        Clear-Host
        Show-Menu

        $choice = Read-Host "Select option"

        $logFiles = Get-ChildItem -Path $script:LogDir -Filter "*.log" | Sort-Object LastWriteTime

        if ($choice -match '^\d+$') {
            $index = [int]$choice - 1
            if ($index -ge 0 -and $index -lt $logFiles.Count) {
                $selectedLog = $logFiles[$index].FullName

                Write-Host ""
                Write-Host "1) View full log"
                Write-Host "2) View last 50 lines"
                Write-Host "3) View only prompts"
                Write-Host "4) View only responses"
                Write-Host "5) View only errors"
                $viewMode = Read-Host "Select view mode"

                switch ($viewMode) {
                    '1' { Show-LogContent -LogFile $selectedLog -Mode 'full' }
                    '2' { Show-LogContent -LogFile $selectedLog -Mode 'tail' }
                    '3' { Show-LogContent -LogFile $selectedLog -Mode 'prompts' }
                    '4' { Show-LogContent -LogFile $selectedLog -Mode 'responses' }
                    '5' { Show-LogContent -LogFile $selectedLog -Mode 'errors' }
                }
            }
        }
        elseif ($choice -match '^[Ff]$') {
            $latestLog = ($logFiles | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
            if ($latestLog) {
                Write-Host "Following $($latestLog)... (Ctrl+C to stop)" -ForegroundColor Yellow
                Show-LogContent -LogFile $latestLog -Mode 'follow'
            }
        }
        elseif ($choice -match '^[Aa]$') {
            Get-Content ($logFiles.FullName) | Out-Host -Paging
        }
        elseif ($choice -match '^[Pp]$') {
            $allContent = Get-Content ($logFiles.FullName) -Raw
            $pattern = '(?s)=== PROMPT SENT TO CLAUDE ===.*?=== END OF PROMPT ==='
            if ($allContent -match $pattern) {
                [regex]::Matches($allContent, $pattern) | ForEach-Object { $_.Value } | Out-Host -Paging
            }
        }
        elseif ($choice -match '^[Rr]$') {
            $allContent = Get-Content ($logFiles.FullName) -Raw
            $pattern = '(?s)=== CLAUDE RESPONSE START ===.*?=== CLAUDE RESPONSE END ==='
            if ($allContent -match $pattern) {
                [regex]::Matches($allContent, $pattern) | ForEach-Object { $_.Value } | Out-Host -Paging
            }
        }
        elseif ($choice -match '^[Ee]$') {
            Select-String -Path ($logFiles.FullName) -Pattern "(ERROR|FAILED|Failed)" | Out-Host -Paging
        }
        elseif ($choice -match '^[Qq]$') {
            Write-Host "Goodbye!"
            exit 0
        }

        Write-Host ""
        Read-Host "Press Enter to continue" | Out-Null
    }
}

Start-LogViewer
