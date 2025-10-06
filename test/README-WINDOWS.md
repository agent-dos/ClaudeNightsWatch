# Testing Claude Nights Watch - Windows PowerShell

This directory contains test scripts for testing the PowerShell version of Claude Nights Watch.

## Test Files

### PowerShell Scripts
- `test-immediate-execution.ps1` - Run a single task immediately without waiting for the 5-hour window
- `test-simple.ps1` - Quick test with a simple task to verify basic functionality

### Bash Scripts (Original)
- `test-immediate-execution.sh` - Bash version
- `test-simple.sh` - Bash version

### Sample Tasks
- `test-task-simple.md` - Simple file creation task for basic testing
- `test-rules-simple.md` - Minimal safety rules for the simple test

## Running Tests

### 1. Basic Functionality Test

From PowerShell in the test directory:
```powershell
.\test-simple.ps1
```

This will:
- Copy test task/rules to the main directory
- Execute the task immediately
- Clean up after completion
- Show you where to find the logs

### 2. Manual Test Execution

To test with your own task:
```powershell
cd ..  # Go to main directory
.\test\test-immediate-execution.ps1
```

### 3. Testing the Daemon

To test the full daemon workflow:
```powershell
cd ..  # Go to main directory
# Create your task.md and rules.md
.\claude-nights-watch-manager.ps1 start
# Monitor with: .\claude-nights-watch-manager.ps1 status
```

## Test Safety

The test scripts include safety features:
- Preview prompts before execution
- Ask for confirmation
- Log everything to `logs/` directory
- Use restricted test rules to prevent unwanted actions

## Troubleshooting Tests

If tests fail:
1. Check logs in `..\logs\claude-nights-watch-test.log`
2. Verify Claude CLI is installed: `Get-Command claude`
3. Ensure you have active Claude usage: `ccusage blocks`
4. Check PowerShell version: `$PSVersionTable.PSVersion` (need 7.0+)
5. Check execution policy: `Get-ExecutionPolicy`

## Creating Your Own Tests

1. Create a new task file: `my-test-task.md`
2. Create corresponding rules: `my-test-rules.md`
3. Copy and modify `test-simple.ps1` to use your files
4. Run and check logs for results

## Expected Test Output

After running `test-simple.ps1`, you should see:
- `test-output.txt` created in the main directory
- Logs in `logs\claude-nights-watch-test.log`
- Success message from Claude

## Differences from Bash Tests

- Use `.ps1` extension instead of `.sh`
- Run with `.\` prefix instead of `./`
- File backup uses `Move-Item` instead of `mv`
- Path handling uses `Join-Path` for Windows compatibility
