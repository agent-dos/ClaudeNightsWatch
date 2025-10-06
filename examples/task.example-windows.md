# Example Task for Claude Nights Watch (Windows Edition)

## Project: Automated PowerShell Module Review and Improvement

### Objectives:
1. Review all PowerShell files (.ps1, .psm1) in the src\ directory
2. Identify and fix any PSScriptAnalyzer issues
3. Add missing comment-based help to functions
4. Create a summary report of changes

### Specific Tasks:

#### 1. Code Quality Check
- Run PSScriptAnalyzer on all PowerShell files
- Fix any Error and Warning level issues found
- Ensure PowerShell best practices compliance
- Check for approved verb usage (Get-, Set-, New-, etc.)

**Commands to use:**
```powershell
# Install PSScriptAnalyzer if needed
Install-Module -Name PSScriptAnalyzer -Scope CurrentUser -Force

# Run analysis
$results = Invoke-ScriptAnalyzer -Path .\src -Recurse
$results | Where-Object Severity -in 'Error','Warning' | Format-Table
```

#### 2. Documentation
- Add comment-based help to all public functions
- Update README.md with any new features
- Generate PowerShell help documentation
- Ensure Get-Help works for all functions

**Help format:**
```powershell
<#
.SYNOPSIS
    Brief description
.DESCRIPTION
    Detailed description
.PARAMETER Name
    Parameter description
.EXAMPLE
    Example usage
#>
```

#### 3. Testing
- Run existing Pester tests
- Add tests for any uncovered functions
- Ensure all tests pass
- Generate code coverage report

**Commands to use:**
```powershell
# Install Pester if needed
Install-Module -Name Pester -Scope CurrentUser -Force

# Run tests
Invoke-Pester -Path .\tests -CodeCoverage .\src\*.ps1 -CodeCoverageOutputFile .\coverage.xml
```

#### 4. Module Manifest
- Validate or create module manifest (.psd1)
- Update version number following semantic versioning
- Add all exported functions to manifest
- Include proper metadata (author, description, tags)

**Commands to use:**
```powershell
# Test manifest
Test-ModuleManifest -Path .\MyModule.psd1

# Update version
Update-ModuleManifest -Path .\MyModule.psd1 -ModuleVersion "1.1.0"
```

#### 5. Final Report
- Create a CHANGES.md file in the logs\ directory
- List all modifications made
- Include before/after PSScriptAnalyzer metrics
- Include test coverage statistics

**Report template:**
```markdown
# Automated Improvements Report

## PSScriptAnalyzer Results
- Before: X errors, Y warnings
- After: A errors, B warnings
- Fixed: [list of issues]

## Documentation
- Functions documented: X/Y
- Coverage: Z%

## Tests
- Tests added: N
- Total tests: M
- All passing: Yes/No

## Files Modified
- file1.ps1: [changes]
- file2.psm1: [changes]
```

### Constraints:
- Do not modify any files outside the project directory
- Do not modify files in C:\Windows or C:\Program Files
- Create a new branch called 'automated-improvements'
- Commit changes with descriptive messages
- Use PowerShell 7+ commands only
- Do not require Administrator elevation

### Git Workflow:
```powershell
# Create new branch
git checkout -b automated-improvements

# Make changes, then commit
git add .
git commit -m "Fix PSScriptAnalyzer warnings in module"

# Continue with more commits as needed
git commit -m "Add comment-based help to all functions"
git commit -m "Add Pester tests for uncovered functions"
```

### Success Criteria:
- All Pester tests pass
- No Error-level PSScriptAnalyzer issues
- Documentation coverage > 80%
- Clean git history with atomic commits
- Module manifest is valid
- Get-Help works for all exported functions

### Expected Deliverables:
1. Updated PowerShell files with fixes
2. Enhanced documentation
3. New or updated Pester tests
4. CHANGES.md report in logs\ directory
5. Git commits on 'automated-improvements' branch

### Tools Required:
- PowerShell 7+
- PSScriptAnalyzer module
- Pester module
- Git for Windows

### Safety Checks:
Before executing any changes:
1. Verify current directory is the project root
2. Confirm no system files will be modified
3. Ensure backup branch exists
4. Test changes don't break existing functionality
