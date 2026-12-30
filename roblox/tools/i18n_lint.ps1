#requires -Version 5.1
# I18n Lint Script - fails on hardcoded player-facing text literals in .luau files.
# Exit code: 0 = no violations, 1 = violations found.

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$luauFiles = Get-ChildItem -Path $repoRoot -Filter "*.luau" -Recurse | Where-Object {
    $_.FullName -notlike "*\node_modules\*" -and $_.FullName -notlike "*\.lune\*"
}

$violationCount = 0

foreach ($file in $luauFiles) {
    $lines = Get-Content -Path $file.FullName
    $lineNum = 0
    foreach ($line in $lines) {
        $lineNum++
        if ($line -match 'I18n\(') { continue }
        if ($line -match '\.Text\s*=\s*"([^"]*)"') {
            $value = $matches[1]
            if ($value -eq "") { continue }
            if ($value -eq "EN" -or $value -eq "ES") { continue }
            if ($line -match '\.Text\s*=\s*text\b') { continue }
            Write-Host ("VIOLATION: " + $file.Name + ":" + $lineNum + " - '" + $value + "'")
            $violationCount++
        }
    }
}

if ($violationCount -eq 0) {
    Write-Host "I18n LINT PASSED - no hardcoded player-facing text literals."
    exit 0
} else {
    Write-Host ("I18n LINT FAILED - " + $violationCount + " hardcoded text literal(s) found.")
    exit 1
}
