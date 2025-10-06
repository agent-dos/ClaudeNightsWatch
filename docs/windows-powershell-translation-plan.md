# Windows PowerShell 7 Translation Plan

## Overview
This document outlines the plan to translate 4 bash shell scripts to PowerShell 7 for Windows compatibility.

## Target Scripts
1. `claude-nights-watch-daemon.sh` - Main daemon for autonomous task execution
2. `claude-nights-watch-manager.sh` - Daemon management interface
3. `setup-nights-watch.sh` - Interactive setup wizard
4. `view-logs.sh` - Log viewer with filtering

## Key Translation Challenges

### 1. Process Management
**Bash Approach:**
- Uses PID files to track background processes
- `nohup` for background execution
- `kill -0` to check if process exists
- Signal handling (SIGTERM, SIGINT)

**PowerShell Solution:**
- Use `Start-Process` with `-NoNewWindow` or `Start-Job`
- Store PID in file, use `Get-Process -Id` to check existence
- Use `Register-EngineEvent` for cleanup handlers
- `Stop-Process` for termination

### 2. Date/Time Handling
**Bash Approach:**
- `date +%s` for epoch timestamps
- `date -d "@epoch"` for conversion
- Multiple date format parsing

**PowerShell Solution:**
- `[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()`
- `[DateTimeOffset]::FromUnixTimeSeconds($epoch).LocalDateTime`
- `.ParseExact()` for specific formats

### 3. Command Availability Checks
**Bash Approach:**
- `command -v ccusage &> /dev/null`

**PowerShell Solution:**
- `Get-Command ccusage -ErrorAction SilentlyContinue`
- `Test-Path` for file checks

### 4. Color Output
**Bash Approach:**
- ANSI escape codes: `\033[0;32m`, etc.

**PowerShell Solution:**
- `Write-Host -ForegroundColor Green`
- Can also use ANSI codes with PS7: `$PSStyle.Foreground.Green`

### 5. File Operations
**Bash Approach:**
- `mkdir -p`, `cat`, `tee`, `head`, `tail`, `wc`

**PowerShell Solution:**
- `New-Item -ItemType Directory -Force`
- `Get-Content`, `Set-Content`, `Tee-Object`
- `Get-Content -First`, `Get-Content -Last`
- `Measure-Object -Line`

### 6. Background Processes & Logging
**Bash Approach:**
- `command 2>&1 | tee -a $LOG &`
- Wait for background PID

**PowerShell Solution:**
- `Start-Process` with redirection
- `Start-Job` for background tasks
- `Receive-Job` to get output

### 7. Interactive Input
**Bash Approach:**
- `read -p "prompt" VAR`
- `read -n 1 -r`

**PowerShell Solution:**
- `Read-Host -Prompt "prompt"`
- `$host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")`

### 8. Signal Handling & Cleanup
**Bash Approach:**
- `trap cleanup SIGTERM SIGINT`

**PowerShell Solution:**
- `Register-EngineEvent PowerShell.Exiting`
- Try/Finally blocks
- `$Error.Clear()` for error handling

## Translation Strategy for Each Script

### 1. claude-nights-watch-daemon.ps1

**Core Functions to Implement:**
- `Write-Log` - Logging with timestamps
- `Test-StartTimeReached` - Check if scheduled start time is reached
- `Get-TimeUntilStart` - Calculate wait time
- `Get-CcUsageCommand` - Find available ccusage command
- `Get-MinutesUntilReset` - Parse ccusage JSON output
- `Get-TaskPrompt` - Prepare task with rules
- `Invoke-TaskExecution` - Execute task via Claude CLI
- `Get-SleepDuration` - Calculate next check interval
- `Start-DaemonLoop` - Main monitoring loop

**Key Differences:**
- Replace signal trap with try/finally
- Use Jobs or separate process for Claude execution
- JSON parsing with `ConvertFrom-Json`
- Process management with Get-Process/Stop-Process

### 2. claude-nights-watch-manager.ps1

**Core Functions to Implement:**
- `Write-ColorOutput` - Colored console output
- `Start-Daemon` - Launch daemon process
- `Stop-Daemon` - Gracefully stop daemon
- `Get-DaemonStatus` - Check daemon state
- `Restart-Daemon` - Stop and start
- `Show-Logs` - Display logs
- `Show-Task` - Display task file

**Key Differences:**
- Parameter handling with proper PS param blocks
- Use `Start-Process` for daemon launch
- Process checking with Get-Process
- File existence checks with Test-Path

### 3. setup-nights-watch.ps1

**Core Functions to Implement:**
- `Write-Header` - Display setup header
- `Test-ClaudeInstalled` - Check for Claude CLI
- `Test-CcUsageInstalled` - Check for ccusage
- `New-TaskFile` - Create/edit task.md
- `New-RulesFile` - Create/edit rules.md
- `Start-DaemonSetup` - Configure daemon startup

**Key Differences:**
- Interactive prompts with Read-Host
- File creation with here-strings `@" "@`
- Editor launching with `Start-Process notepad`
- Conditional logic remains similar

### 4. view-logs.ps1

**Core Functions to Implement:**
- `Show-LogMenu` - Display interactive menu
- `Show-LogContent` - View logs with filters
- `Get-LogFiles` - List available logs
- `Watch-Log` - Follow log in real-time

**Key Differences:**
- Menu loop with Read-Host
- File size with `(Get-Item).Length`
- Content filtering with `Select-String`
- Real-time following with `Get-Content -Wait -Tail`

## Environment Variables & Paths

**Bash:**
- `CLAUDE_NIGHTS_WATCH_DIR=${CLAUDE_NIGHTS_WATCH_DIR:-$(dirname "$0")}`
- `$HOME/.claude-last-activity`

**PowerShell:**
- `$env:CLAUDE_NIGHTS_WATCH_DIR ?? $PSScriptRoot`
- `$env:USERPROFILE\.claude-last-activity`

## Testing Strategy

1. **Unit Testing**
   - Test each function independently
   - Mock external commands (claude, ccusage)
   - Test edge cases (missing files, invalid times)

2. **Integration Testing**
   - Test full daemon lifecycle
   - Test manager commands
   - Test log viewing
   - Test setup wizard

3. **Windows-Specific Testing**
   - Path handling with backslashes
   - Line endings (CRLF vs LF)
   - Process creation and termination
   - File locking behavior

## Implementation Order

1. **Phase 1: Core Utilities**
   - Create shared module with common functions
   - Logging, color output, file operations
   - Date/time helpers

2. **Phase 2: Daemon Script**
   - Implement daemon.ps1 (most complex)
   - Test process management
   - Test task execution

3. **Phase 3: Manager Script**
   - Implement manager.ps1
   - Test daemon control
   - Test status reporting

4. **Phase 4: Support Scripts**
   - Implement setup.ps1
   - Implement view-logs.ps1
   - Integration testing

5. **Phase 5: Documentation & Polish**
   - Update README for Windows
   - Add installation instructions
   - Error handling improvements

## Compatibility Notes

**PowerShell 7 Requirements:**
- Windows 10/11 or Server 2019+
- PowerShell 7.0+ (for cross-platform features)
- Execution policy must allow scripts

**External Dependencies:**
- Claude CLI (required)
- ccusage (optional, for accurate timing)
- Git Bash (optional, for awk/grep in log viewer)

## Risk Mitigation

**Potential Issues:**
1. **Antivirus Interference** - Background processes may trigger AV
   - Solution: Digital signing, exclusion rules

2. **Path Spaces** - Windows paths often contain spaces
   - Solution: Quote all paths, use `Join-Path`

3. **Console Encoding** - UTF-8 issues
   - Solution: Set `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8`

4. **Process Permissions** - UAC may block operations
   - Solution: Document privilege requirements

## Success Criteria

- [ ] All 4 scripts translated and functional
- [ ] Daemon can start/stop reliably
- [ ] Task execution works with Claude CLI
- [ ] Log viewing displays correctly
- [ ] Setup wizard completes successfully
- [ ] No bash dependencies required
- [ ] Documentation updated for Windows users

## Confidence Level

**Translation Feasibility: 9/10**
- PowerShell 7 has excellent feature parity with bash
- Most challenges have well-known solutions
- Main risk is subtle process management differences

**Time Estimate:**
- Daemon script: 3-4 hours
- Manager script: 2 hours
- Setup script: 1-2 hours
- View logs script: 1-2 hours
- Testing & debugging: 2-3 hours
- **Total: 9-13 hours**

## Next Steps

1. Review and approve this plan
2. Begin Phase 1 implementation
3. Test incrementally
4. Iterate based on findings
