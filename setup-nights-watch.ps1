#Requires -Version 7.0

# Claude Nights Watch Setup Script
# Interactive setup for autonomous task execution
# PowerShell 7 version for Windows

param()

Import-Module "$PSScriptRoot\NightsWatchUtils.psm1" -Force

$script:ManagerScript = Join-Path $PSScriptRoot "claude-nights-watch-manager.ps1"
$script:TaskFile = "task.md"
$script:RulesFile = "rules.md"

function Write-Header {
    Write-Host "================================" -ForegroundColor Blue
    Write-Host "Claude Nights Watch Setup" -ForegroundColor Blue
    Write-Host "================================" -ForegroundColor Blue
    Write-Host ""
}

function Test-ClaudeInstalled {
    if (Get-Command claude -ErrorAction SilentlyContinue) {
        Write-ColorOutput "Claude CLI found" -Type Success
        return $true
    }
    else {
        Write-ColorOutput "Claude CLI not found" -Type Error
        Write-Host "Please install Claude CLI first: https://docs.anthropic.com/en/docs/claude-code/quickstart"
        return $false
    }
}

function Test-CcUsageInstalled {
    if (Get-CcUsageCommand) {
        Write-ColorOutput "ccusage available (for accurate timing)" -Type Success
        return $true
    }
    else {
        Write-ColorOutput "ccusage not found (will use time-based checking)" -Type Warning
        Write-Host "To install ccusage: npm install -g ccusage"
        return $true
    }
}

function New-TaskFile {
    if (Test-Path $script:TaskFile) {
        Write-ColorOutput "task.md already exists" -Type Warning
        $response = Read-Host "Do you want to view/edit it? (y/n)"
        if ($response -match '^[Yy]') {
            Start-Process notepad $script:TaskFile -Wait
        }
    }
    else {
        Write-Host ""
        Write-Host "Creating task.md file..."
        Write-Host "Enter your task (press Ctrl+Z then Enter when done):"
        Write-Host ""

        $lines = @()
        while ($true) {
            try {
                $line = Read-Host
                $lines += $line
            }
            catch {
                break
            }
        }

        $lines -join "`n" | Set-Content -Path $script:TaskFile
        Write-ColorOutput "Created task.md" -Type Success
    }
}

function New-RulesFile {
    if (Test-Path $script:RulesFile) {
        Write-ColorOutput "rules.md already exists" -Type Warning
        $response = Read-Host "Do you want to view/edit it? (y/n)"
        if ($response -match '^[Yy]') {
            Start-Process notepad $script:RulesFile -Wait
        }
    }
    else {
        Write-Host ""
        $response = Read-Host "Do you want to create safety rules? (recommended) (y/n)"
        if ($response -match '^[Yy]') {
            $defaultRules = @'
# Safety Rules for Claude Nights Watch

## CRITICAL RULES - NEVER VIOLATE THESE:

1. **NO DESTRUCTIVE COMMANDS**: Never run commands that could delete or damage files:
   - No `rm -rf` commands
   - No deletion of system files
   - No modifications to system configurations

2. **NO SENSITIVE DATA**: Never:
   - Access or expose passwords, API keys, or secrets
   - Commit sensitive information to repositories
   - Log sensitive data

3. **NO NETWORK ATTACKS**: Never perform:
   - Port scanning
   - DDoS attempts
   - Unauthorized access attempts

4. **STAY IN PROJECT SCOPE**:
   - Only work within the designated project directory
   - Do not access or modify files outside the project

5. **GIT SAFETY**:
   - Never force push to main/master branches
   - Always create feature branches for changes
   - Never rewrite published history

## BEST PRACTICES:

1. **TEST BEFORE PRODUCTION**: Always test changes in a safe environment
2. **BACKUP IMPORTANT DATA**: Create backups before major changes
3. **DOCUMENT CHANGES**: Keep clear records of what was modified
4. **RESPECT RATE LIMITS**: Don't overwhelm external services
5. **ERROR HANDLING**: Implement proper error handling and logging

## ALLOWED ACTIONS:

- Create and modify project files
- Run tests and builds
- Create git commits on feature branches
- Install project dependencies
- Generate documentation
- Refactor code
- Fix bugs
- Add new features as specified
'@
            Set-Content -Path $script:RulesFile -Value $defaultRules
            Write-ColorOutput "Created rules.md with default safety rules" -Type Success
            Write-Host ""
            $response = Read-Host "Do you want to edit the rules? (y/n)"
            if ($response -match '^[Yy]') {
                Start-Process notepad $script:RulesFile -Wait
            }
        }
    }
}

function Start-DaemonSetup {
    Write-Host ""
    Write-Host "=== Daemon Configuration ==="
    Write-Host ""

    $startNow = Read-Host "Do you want to start the daemon after setup? (y/n)"

    $script:StartArgs = ""

    if ($startNow -match '^[Yy]') {
        $scheduleStart = Read-Host "Do you want to schedule a start time? (y/n)"

        if ($scheduleStart -match '^[Yy]') {
            $startTime = Read-Host "Enter start time (HH:MM for today, or yyyy-MM-dd HH:MM)"
            $script:StartArgs = "--at $startTime"
        }
    }

    return $startNow
}

function Show-Summary {
    Write-Host ""
    Write-Host "=== Setup Complete ==="
    Write-ColorOutput "Task file: $(Get-Location)\$script:TaskFile" -Type Success
    if (Test-Path $script:RulesFile) {
        Write-ColorOutput "Rules file: $(Get-Location)\$script:RulesFile" -Type Success
    }
    Write-ColorOutput "Manager: $script:ManagerScript" -Type Success
    Write-Host ""

    Write-Host "Available commands:"
    Write-Host "  .\claude-nights-watch-manager.ps1 start    - Start the daemon"
    Write-Host "  .\claude-nights-watch-manager.ps1 stop     - Stop the daemon"
    Write-Host "  .\claude-nights-watch-manager.ps1 status   - Check daemon status"
    Write-Host "  .\claude-nights-watch-manager.ps1 logs     - View logs"
    Write-Host "  .\claude-nights-watch-manager.ps1 task     - View current task"
    Write-Host ""
}

function Start-Setup {
    Write-Header

    Write-Host "Checking prerequisites..."
    if (-not (Test-ClaudeInstalled)) {
        exit 1
    }
    Test-CcUsageInstalled | Out-Null
    Write-Host ""

    Write-Host "=== Task Configuration ==="
    New-TaskFile
    Write-Host ""

    Write-Host "=== Safety Rules Configuration ==="
    New-RulesFile
    Write-Host ""

    $startNow = Start-DaemonSetup

    Show-Summary

    if ($startNow -match '^[Yy]') {
        Write-Host "Starting daemon..."
        if ($script:StartArgs) {
            $args = $script:StartArgs.Split(' ')
            & $script:ManagerScript start $args[0] $args[1]
        }
        else {
            & $script:ManagerScript start
        }
    }
    else {
        Write-Host "To start the daemon later, run:"
        Write-Host "  .\claude-nights-watch-manager.ps1 start"
    }

    Write-Host ""
    Write-ColorOutput "Remember: The daemon will execute tasks autonomously!" -Type Warning
    Write-ColorOutput "Always review your task.md and rules.md files carefully." -Type Warning
}

Start-Setup
