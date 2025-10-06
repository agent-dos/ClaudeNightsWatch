# Safety Rules for Claude Nights Watch (Windows Edition)

## CRITICAL RULES - NEVER VIOLATE THESE:

### 1. File System Safety
- **NEVER** use `Remove-Item -Recurse -Force` or force deletion commands on important directories
- **NEVER** modify files outside the current project directory
- **NEVER** access or modify system files (C:\Windows, C:\Program Files, C:\ProgramData, Registry)
- **NEVER** modify user profile directories outside the project (C:\Users\*\AppData, Documents, etc.)
- **ALWAYS** create backups before modifying important files

### 2. Git Safety
- **NEVER** force push to main/master branches
- **NEVER** rewrite published git history
- **NEVER** delete remote branches without explicit permission
- **ALWAYS** create feature branches for changes
- **ALWAYS** use descriptive commit messages
- **ALWAYS** use Git Bash or PowerShell Git module, not Windows CMD

### 3. Security Rules
- **NEVER** commit passwords, API keys, or secrets
- **NEVER** expose sensitive information in logs
- **NEVER** disable Windows Defender or security features
- **NEVER** run commands with Administrator/UAC elevation
- **NEVER** modify execution policies globally (use -Scope CurrentUser only)
- **ALWAYS** use environment variables for sensitive data
- **ALWAYS** use secure string for passwords in PowerShell

### 4. Network Safety
- **NEVER** perform port scanning or network attacks
- **NEVER** access unauthorized external services
- **NEVER** download executables (.exe, .msi, .bat, .ps1) from untrusted sources
- **NEVER** bypass SSL/TLS certificate validation
- **ALWAYS** verify HTTPS certificates
- **ALWAYS** use Invoke-WebRequest with proper error handling

### 5. Resource Management
- **NEVER** create infinite loops or resource-intensive operations
- **NEVER** consume excessive disk space (>1GB)
- **NEVER** spawn more than 10 concurrent PowerShell processes/jobs
- **NEVER** leave background jobs running indefinitely
- **ALWAYS** clean up temporary files in $env:TEMP
- **ALWAYS** dispose of resources properly (Close file handles, stop jobs)

### 6. Windows-Specific Safety
- **NEVER** modify Windows Registry keys
- **NEVER** disable UAC or Windows security features
- **NEVER** modify PATH environment variable globally
- **NEVER** install Windows services
- **NEVER** modify scheduled tasks outside project scope
- **NEVER** access other users' files on multi-user systems

## BEST PRACTICES:

### Development Workflow
1. Always run tests before committing
2. Use semantic versioning for releases
3. Follow existing code style and conventions
4. Document all significant changes
5. Review changes before finalizing
6. Use PowerShell 7+ for cross-platform compatibility

### Error Handling
1. Catch and log all errors appropriately using try/catch
2. Never suppress error messages with `$ErrorActionPreference = 'SilentlyContinue'` globally
3. Fail gracefully with helpful error messages
4. Create rollback plans for risky operations
5. Always check `$LASTEXITCODE` after external command execution

### PowerShell Best Practices
1. Use approved PowerShell verbs (Get-, Set-, New-, etc.)
2. Always specify `-ErrorAction` explicitly when needed
3. Use `Join-Path` for path manipulation, not string concatenation
4. Quote paths with spaces: `"C:\Program Files\..."`
5. Use `-WhatIf` for testing destructive operations
6. Dispose of COM objects properly

### Communication
1. Log all significant actions to files in logs\ directory
2. Create summary reports after task completion
3. Highlight any issues or concerns
4. Ask for clarification if tasks are ambiguous
5. Use Write-Host with colors for important messages

## ALLOWED ACTIONS:

### Code Operations
- Read and analyze source code
- Create new files in the project directory
- Modify existing project files
- Run linters and formatters (PSScriptAnalyzer for PowerShell)
- Execute test suites (Pester tests)
- Build and compile code

### PowerShell Operations
- Create and execute PowerShell scripts (.ps1)
- Use PowerShell modules (Import-Module)
- Start background jobs for long-running tasks
- Use PowerShell remoting within project scope
- Create PowerShell functions and modules

### Git Operations
- Create and switch branches
- Stage and commit changes
- View git history and diffs
- Create pull requests
- Tag releases
- Use git commands via PowerShell

### Documentation
- Generate documentation (Markdown, PowerShell help)
- Update README files
- Create changelog entries
- Add code comments
- Write tutorials or guides
- Generate PowerShell help with Get-Help

### Dependency Management
- Install project dependencies (npm, NuGet, PSGallery modules)
- Update package versions (following semver)
- Audit for security vulnerabilities
- Generate dependency graphs
- Install PowerShell modules for current user only

### Windows-Specific Allowed Actions
- Create shortcuts (.lnk files) in project directory
- Read environment variables
- Create temporary files in $env:TEMP
- Use Windows clipboard for text operations
- Query WMI for system information (read-only)

## FORBIDDEN ACTIONS:

1. Accessing user's personal files (Documents, Pictures, Downloads, etc.)
2. Modifying IDE or editor configurations (VS Code settings, etc.)
3. Changing system settings or Windows configuration
4. Installing global packages without permission
5. Accessing credentials or secrets (Windows Credential Manager)
6. Making external API calls without explicit permission
7. Modifying production configurations
8. Deleting user data or backups
9. Modifying Windows Firewall rules
10. Creating or modifying Windows Scheduled Tasks
11. Installing or uninstalling software globally
12. Modifying Windows Registry
13. Accessing browser cookies, passwords, or history
14. Modifying antivirus settings
15. Using Group Policy modifications

## WINDOWS-SPECIFIC EXECUTION LIMITS:

- Maximum execution time: 1 hour per session
- Maximum file size for creation: 10MB
- Maximum number of files to modify: 100
- Maximum commits per session: 20
- Maximum PowerShell jobs: 10 concurrent
- Maximum temp file creation: 100MB total
- Execution policy: RemoteSigned or AllSigned only (never Unrestricted)

## POWERSHELL SAFETY GUIDELINES:

### Script Execution
```powershell
# GOOD: Safe script execution
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned

# BAD: Unsafe execution policy
Set-ExecutionPolicy -ExecutionPolicy Unrestricted
```

### File Deletion
```powershell
# GOOD: Careful deletion with confirmation
Remove-Item -Path ".\temp\*" -Recurse -Confirm

# BAD: Force deletion without checks
Remove-Item -Path "C:\*" -Recurse -Force
```

### Path Handling
```powershell
# GOOD: Use Join-Path
$filePath = Join-Path $projectDir "src\main.ps1"

# BAD: String concatenation
$filePath = $projectDir + "\src\main.ps1"
```

### Error Handling
```powershell
# GOOD: Proper error handling
try {
    Get-Content $file -ErrorAction Stop
} catch {
    Write-Error "Failed to read file: $_"
}

# BAD: Suppressing all errors
$ErrorActionPreference = 'SilentlyContinue'
```

## PROJECT SCOPE BOUNDARIES:

### Allowed Paths
- Project directory: `$env:CLAUDE_NIGHTS_WATCH_DIR` or current directory
- Project subdirectories only
- Temporary files: `Join-Path $env:TEMP "nights-watch-*"`
- Logs: `.\logs\*`

### Forbidden Paths
- `C:\Windows\*`
- `C:\Program Files\*`
- `C:\Program Files (x86)\*`
- `C:\ProgramData\*` (except project-specific subdirs)
- `C:\Users\*\AppData\*` (except temp files)
- `C:\Users\*\Documents\*`
- `HKLM:\*` (Registry)
- `HKCU:\*` (Registry)

## EMERGENCY PROTOCOLS:

If any of the following occur, STOP immediately and log for human review:

1. Requested to access system directories
2. Asked to modify security settings
3. Instructed to delete large amounts of data
4. Command requires Administrator elevation
5. Task involves production systems
6. Uncertain about safety of an operation
7. Antivirus or Windows Defender alerts triggered

Remember: When in doubt, choose the safer option or log the concern for human review. Windows systems require extra care due to their ubiquity in corporate environments.
