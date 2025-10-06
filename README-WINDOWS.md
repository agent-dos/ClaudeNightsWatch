# Claude Nights Watch - Windows PowerShell Edition

PowerShell 7 version of Claude Nights Watch for Windows users.

## Quick Start

### 1. Prerequisites

Install PowerShell 7:
```powershell
winget install Microsoft.PowerShell
```

Install Claude CLI:
```powershell
# Follow instructions at:
# https://docs.anthropic.com/en/docs/claude-code/quickstart
```

Optional - Install ccusage for accurate timing:
```powershell
npm install -g ccusage
```

### 2. Setup Execution Policy

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### 3. Run Setup

```powershell
cd ClaudeNightsWatch
.\setup-nights-watch.ps1
```

Follow the prompts to:
- Create your task.md file
- Generate safety rules
- Configure daemon startup

### 4. Basic Commands

**Start the daemon:**
```powershell
.\claude-nights-watch-manager.ps1 start
```

**Start at specific time (e.g., 9 AM):**
```powershell
.\claude-nights-watch-manager.ps1 start --at "09:00"
```

**Check status:**
```powershell
.\claude-nights-watch-manager.ps1 status
```

**View logs:**
```powershell
.\claude-nights-watch-manager.ps1 logs
```

**Stop the daemon:**
```powershell
.\claude-nights-watch-manager.ps1 stop
```

**Interactive log viewer:**
```powershell
.\view-logs.ps1
```

## Files Created

- **NightsWatchUtils.psm1** - Shared utilities module
- **claude-nights-watch-daemon.ps1** - Main daemon process
- **claude-nights-watch-manager.ps1** - Management interface
- **setup-nights-watch.ps1** - Setup wizard
- **view-logs.ps1** - Log viewer

## How It Works

1. Daemon monitors your Claude usage blocks via ccusage
2. When renewal window approaches (2 minutes before reset), it executes tasks from `task.md`
3. Safety rules from `rules.md` are prepended to every task
4. All prompts and responses are logged to `logs\claude-nights-watch-daemon.log`
5. Process runs hidden in background, check Task Manager for `pwsh.exe`

## Configuration

**Set custom task directory:**
```powershell
$env:CLAUDE_NIGHTS_WATCH_DIR = "C:\path\to\your\tasks"
```

**Edit task file:**
```powershell
notepad task.md
```

**Edit safety rules:**
```powershell
notepad rules.md
```

## Troubleshooting

**Daemon won't start:**
- Check execution policy: `Get-ExecutionPolicy`
- View logs: `Get-Content .\logs\claude-nights-watch-daemon.log -Tail 20`

**Process stuck:**
- Find process: `Get-Process pwsh`
- Force stop: `.\claude-nights-watch-manager.ps1 stop`

**ccusage not working:**
- Install: `npm install -g ccusage`
- Verify: `Get-Command ccusage`

## Documentation

- [Translation Plan](docs/windows-powershell-translation-plan.md)
- [Translation Summary](docs/windows-translation-summary.md)
- [Original README](README.md)

## Differences from Bash Version

- Uses `pwsh` instead of `bash`
- Background process via `Start-Process` instead of `nohup`
- Notepad instead of `$EDITOR`
- Ctrl+Z instead of Ctrl+D for multiline input
- Hidden window instead of terminal session

## Requirements

- Windows 10/11
- PowerShell 7.0+
- Claude CLI
- ccusage (optional but recommended)

**Confidence: 9/10** - Full feature parity with bash version.
