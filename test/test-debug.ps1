# Debug test
$output = & "../claude-nights-watch-manager.ps1" 2>&1 | Out-String
Write-Host "Output:"
Write-Host $output
Write-Host ""
Write-Host "Output length: $($output.Length)"
Write-Host "Match result: $($output -match 'Claude Nights Watch')"
Write-Host "Contains 'Claude': $($output.Contains('Claude'))"
