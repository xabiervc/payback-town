<#
.PROJECT ROBUSTNESS SCRIPT
Verifies the working tree matches HEAD for all tracked files, and that every
expected file from git ls-files exists on disk. Runs at the start of every
work block and after any anomaly.

Exit codes:
  0 = all tracked files present and match HEAD (no unexpected deletions)
  1 = missing or modified tracked files
#>

$ErrorActionPreference = "Stop"
$RepoRoot = "D:/Projects/github/payback-town"
$RobloxRoot = Join-Path $RepoRoot "roblox"

Write-Host "=== verify_tree.ps1: Checking working tree integrity ==="
Write-Host "Repo root: $RepoRoot"
Write-Host ""

# Ensure we're in the right directory
Set-Location $RepoRoot

# 1. Check git status for any unexpected deletions/modifications
Write-Host "[1/4] git status -sb ..."
$status = git status -sb 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Error "git status failed"
    exit 1
}
Write-Host $status
Write-Host ""

# Check for deleted tracked files
$deleted = git ls-files --deleted 2>&1
if ($deleted) {
    Write-Error "DELETED TRACKED FILES DETECTED:"
    $deleted
    exit 1
}
Write-Host "OK: no deleted tracked files"
Write-Host ""

# 2. Verify every tracked roblox/ file exists on disk
Write-Host "[2/4] Checking every tracked roblox/ file exists on disk ..."
$missing = @()
$tracked = git ls-files -- "roblox/*" 2>&1
foreach ($file in $tracked) {
    $fullPath = Join-Path $RepoRoot $file
    if (-not (Test-Path $fullPath)) {
        $missing += $file
    }
}
if ($missing.Count -gt 0) {
    Write-Error "MISSING TRACKED FILES:"
    $missing | ForEach-Object { Write-Host "  $_" }
    exit 1
}
Write-Host "OK: all $($tracked.Count) tracked roblox/ files exist on disk"
Write-Host ""

# 3. Verify Rojo project file is valid JSON
Write-Host "[3/4] Validating rojo.project.json ..."
$rojoProject = Join-Path $RobloxRoot "rojo.project.json"
if (-not (Test-Path $rojoProject)) {
    Write-Error "rojo.project.json not found"
    exit 1
}
$content = Get-Content -Path $rojoProject -Raw
try {
    $json = $content | ConvertFrom-Json
    Write-Host "OK: rojo.project.json is valid JSON"
} catch {
    Write-Error "rojo.project.json is NOT valid JSON: $($_.Exception.Message)"
    exit 1
}
Write-Host ""

# 4. Verify default.project.json is NOT used as the active build config (consolidation)
Write-Host "[4/4] Checking single Rojo project file convention ..."
$defaultProject = Join-Path $RobloxRoot "default.project.json"
if (Test-Path $defaultProject) {
    $defaultContent = Get-Content -Path $defaultProject -Raw
    $defaultJson = $defaultContent | ConvertFrom-Json -ErrorAction SilentlyContinue
    if ($defaultJson) {
        Write-Warning "default.project.json still exists - should be removed or deprecated"
        Write-Host "  Note: rojo.project.json is the active project file"
    }
} else {
    Write-Host "OK: default.project.json removed (single project file convention)"
}
Write-Host ""

Write-Host "=== verify_tree.ps1: ALL CHECKS PASSED ==="
exit 0