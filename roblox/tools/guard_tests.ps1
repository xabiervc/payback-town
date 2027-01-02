<#
.SYNOPSIS
Guard tests for Payback Town test suites.

.DESCRIPTION
Scans all test suite files in roblox/tests/suites/ and enforces guard rules:
 1. No local function definitions named validate*, acquireLock, releaseLock
    (these would shadow production logic; tests must call production modules directly)
 2. No "mirrors" comments in test files (tests must not mirror production internals)
 3. Every suite must require() a production module from ReplicatedStorage
 4. Every mutation-proof claim in docs/LEDGER.md must have a matching test file

Fails (exit 1) if any violation is found.
Passes (exit 0) if all suites are compliant.

.EXAMPLE
    .\guard_tests.ps1
    exit 0  # GREEN: all guards pass
    exit 1  # RED: violation found
#>

[CmdletBinding()]
param(
    [switch]$Proof
)

# --- Configuration ---

$suiteDir = Join-Path $PSScriptRoot "..\tests\suites"
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$ledgerPath = Join-Path $repoRoot "roblox\docs\LEDGER.md"

# Forbidden local function name prefixes in test files.
$forbiddenFunctionPrefixes = @("validate", "acquireLock", "releaseLock")

# Forbidden comment substring.
$forbiddenComment = "mirrors"

# --- Helper Functions ---

function Is-ExceptionFile {
    param($relativePath)
    # Mutation proof files are allowed to define local functions (they test mutation by redefining)
    $mutationProofFiles = @(
        "roblox/tests/suites/MutationSteal.luau",
        "roblox/tests/suites/MutationMerge.luau",
        "roblox/tests/suites/MutationOffline.luau",
        "roblox/tests/suites/MutationPrestige.luau",
        "roblox/tests/suites/MutationGrid.luau"
    )
    foreach ($exc in $mutationProofFiles) {
        if ($relativePath -eq $exc) { return $true }
    }
    return $false
}

function Test-ForbiddenLocalFunctions {
    param($fileContent, $relativePath)

    $violations = @()
    $lines = $fileContent -split "`n"
    $lineNumber = 0

    foreach ($line in $lines) {
        $lineNumber++
        # Match: local function validateSomething(...) or local function acquireLock(...) or local function releaseLock(...)
        if ($line -match 'local\s+function\s+(\w+)') {
            $funcName = $matches[1]
            foreach ($prefix in $forbiddenFunctionPrefixes) {
                if ($funcName.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                    $violations += ("Line " + $lineNumber + ": forbidden local function '" + $funcName + "' (matches prefix '" + $prefix + "')")
                }
            }
        }
    }

    return $violations
}

function Test-ForbiddenComments {
    param($fileContent, $relativePath)

    $violations = @()
    $lines = $fileContent -split "`n"
    $lineNumber = 0

    foreach ($line in $lines) {
        $lineNumber++
        if ($line -match 'mirrors' -or $line -match 'MIRRORS' -or $line -match 'Mirrors') {
            $violations += ("Line " + $lineNumber + ": contains forbidden 'mirrors' comment")
        }
    }

    return $violations
}

function Test-RequiresProductionModule {
    param($fileContent, $relativePath)

    # A test suite must require() something from ReplicatedStorage (production code).
    # Patterns: require("../../ReplicatedStorage/...") or require("../ReplicatedStorage/...")
    if ($fileContent -match 'require\s*\(\s*"[^"]*ReplicatedStorage[^"]*"\s*\)') {
        return $true
    }

    return $false
}

function Test-LedgerMutationProofs {
    param($ledgerContent, $suiteDir)

    $violations = @()

    # Find mutation-proof claims in the ledger.
    # Look for lines that mention "mutation proof" and are VERIFIED.
    # Extract suite name from parenthetical references like "(GameServer)", "(MockStore)".
    # Also handle "Suites M1-M5" which map to Mutation*.luau files.

    $lines = $ledgerContent -split "`n"

    foreach ($line in $lines) {
        if ($line -notmatch 'mutation') { continue }
        if ($line -notmatch 'VERIFIED') { continue }

        # Check for parenthetical suite name: "(GameServer)", "(MockStore)", etc.
        # Skip if the parenthetical looks like a file name (contains ".") or a slash-separated list.
        if ($line -match '\(([^)]+)\)') {
            $parenContent = $matches[1]
            # Skip production module references (contain ".") and slash-separated lists
            if ($parenContent -notlike '*.*' -and $parenContent -notlike '*/*') {
                $suiteName = $parenContent.Trim()
                $suiteFile = Join-Path $suiteDir ($suiteName + ".luau")
                if (-not (Test-Path $suiteFile)) {
                    $violations += "LEDGER mutation claim references suite '$suiteName' but no file $suiteName.luau found in tests/suites/"
                }
            }
        }

        # Check for "Suites M1-M5" pattern -> MutationSteal, MutationMerge, etc.
        if ($line -match 'Suites\s+M\d+-M\d+') {
            $mutationProofFiles = @("MutationSteal", "MutationMerge", "MutationOffline", "MutationPrestige", "MutationGrid")
            foreach ($mf in $mutationProofFiles) {
                $suiteFile = Join-Path $suiteDir ($mf + ".luau")
                if (-not (Test-Path $suiteFile)) {
                    $violations += "LEDGER mutation claim references $mf but no file $mf.luau found in tests/suites/"
                }
            }
        }
    }

    return $violations
}

function Run-GuardScan {
    param($SuiteFiles, $LedgerContent)

    $allViolations = @()
    $checkedFiles = @()

    foreach ($file in $SuiteFiles) {
        $relativePath = $file.FullName.Substring($repoRoot.Path.Length).TrimStart("\/").Replace("\", "/")
        $checkedFiles += $relativePath

        $fileContent = Get-Content -Path $file.FullName -Encoding utf8 -ErrorAction SilentlyContinue
        if (-not $fileContent) { continue }

        # Rule 1: No forbidden local functions (except mutation proof files)
        $isException = Is-ExceptionFile -relativePath $relativePath
        if (-not $isException) {
            $funcViolations = Test-ForbiddenLocalFunctions -fileContent $fileContent -relativePath $relativePath
            foreach ($v in $funcViolations) {
                $allViolations += @{ File = $relativePath; Rule = "No forbidden local functions"; Detail = $v }
            }
        }

        # Rule 2: No "mirrors" comments
        $commentViolations = Test-ForbiddenComments -fileContent $fileContent -relativePath $relativePath
        foreach ($v in $commentViolations) {
            $allViolations += @{ File = $relativePath; Rule = "No mirrors comments"; Detail = $v }
        }

        # Rule 3: Every suite must require a production module
        $requiresProd = Test-RequiresProductionModule -fileContent $fileContent -relativePath $relativePath
        if (-not $requiresProd) {
            $allViolations += @{ File = $relativePath; Rule = "Must require production module"; Detail = "No require() call to ReplicatedStorage production module found" }
        }
    }

    # Rule 4: Ledger mutation-proof claims must have matching test files
    $ledgerViolations = Test-LedgerMutationProofs -ledgerContent $LedgerContent -suiteDir $suiteDir
    foreach ($v in $ledgerViolations) {
        $allViolations += @{ File = "docs/LEDGER.md"; Rule = "Mutation proof has matching test"; Detail = $v }
    }

    return @{ Violations = $allViolations; CheckedFiles = $checkedFiles }
}

function Report-GuardResult {
    param($Result, $Title)

    Write-Host ""
    Write-Host "=== $Title ==="

    if ($Result.Violations.Count -gt 0) {
        Write-Host "Found $($Result.Violations.Count) guard violation(s):"
        Write-Host ""

        foreach ($v in $Result.Violations) {
            Write-Host "FILE: $($v.File)"
            Write-Host "  Rule: $($v.Rule)"
            Write-Host "  Detail: $($v.Detail)"
            Write-Host ""
        }

        Write-Host "Checked files: $($Result.CheckedFiles.Count)"
        Write-Host ""
        Write-Host "GUARD TESTS FAIL exit=1"
        Write-Host ""

        return 1
    } else {
        Write-Host "All test suites pass guard checks."
        Write-Host ""
        Write-Host "Guard rules enforced:"
        Write-Host "  1. No forbidden local functions (validate*, acquireLock, releaseLock)"
        Write-Host "  2. No 'mirrors' comments in test files"
        Write-Host "  3. Every suite requires a production module"
        Write-Host "  4. Ledger mutation-proof claims have matching test files"
        Write-Host ""
        Write-Host "Checked files: $($Result.CheckedFiles.Count)"
        Write-Host ""
        Write-Host "GUARD TESTS PASS exit=0"
        Write-Host ""

        return 0
    }
}

# --- Main Logic ---

if ($Proof) {
    # --- PROOF MODE: RED/GREEN/RED ---
    Write-Host "=== GUARD TESTS PROOF MODE ==="

    # Phase 1: GREEN baseline - clean tree should pass
    $suiteFiles = Get-ChildItem -Path $suiteDir -Filter "*.luau" -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -ne "run_all.luau" }

    $ledgerContent = Get-Content -Path $ledgerPath -Encoding utf8 -ErrorAction SilentlyContinue
    if (-not $ledgerContent) {
        Write-Host "WARNING: Could not read LEDGER.md at $ledgerPath"
        $ledgerContent = ""
    }

    Write-Host ""
    Write-Host "Phase 1: GREEN baseline (clean tree)"
    $scanResult = Run-GuardScan -SuiteFiles $suiteFiles -LedgerContent $ledgerContent
    $greenExit = Report-GuardResult -Result $scanResult -Title "GUARD TESTS (GREEN baseline)"
    if ($greenExit -ne 0) {
        Write-Host "PROOF FAILED: GREEN baseline should pass but got exit $greenExit"
        exit 1
    }

    # Phase 2: RED - inject a forbidden local function into a temp test file
    Write-Host ""
    Write-Host "Phase 2: RED (inject forbidden local function)"
    $tempSuite = Join-Path $suiteDir "__GuardProofTemp.luau"
    $tempContent = @'
--!strict
-- Temporary proof file: defines a forbidden local function
local function validateFake() end
return function()
end
'@
    Set-Content -Path $tempSuite -Value $tempContent -Encoding utf8

    $suiteFilesWithTemp = Get-ChildItem -Path $suiteDir -Filter "*.luau" -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -ne "run_all.luau" }

    $scanResultRed = Run-GuardScan -SuiteFiles $suiteFilesWithTemp -LedgerContent $ledgerContent
    $redExit = Report-GuardResult -Result $scanResultRed -Title "GUARD TESTS (RED - violation injected)"
    if ($redExit -ne 1) {
        Write-Host "PROOF FAILED: RED injection should fail but got exit $redExit"
        Remove-Item -Path $tempSuite -Force
        exit 1
    }

    # Phase 3: GREEN - remove temp file, should pass again
    Write-Host ""
    Write-Host "Phase 3: GREEN after removal (clean tree again)"
    Remove-Item -Path $tempSuite -Force

    $suiteFilesAgain = Get-ChildItem -Path $suiteDir -Filter "*.luau" -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -ne "run_all.luau" }

    $scanResultGreen2 = Run-GuardScan -SuiteFiles $suiteFilesAgain -LedgerContent $ledgerContent
    $greenExit2 = Report-GuardResult -Result $scanResultGreen2 -Title "GUARD TESTS (GREEN after removal)"
    if ($greenExit2 -ne 0) {
        Write-Host "PROOF FAILED: GREEN after removal should pass but got exit $greenExit2"
        exit 1
    }

    Write-Host ""
    Write-Host "=== GUARD TESTS PROOF COMPLETE: RED/GREEN/RED cycle verified ==="
    exit 0
}

# --- Normal mode ---

$suiteFiles = Get-ChildItem -Path $suiteDir -Filter "*.luau" -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -ne "run_all.luau" }

$ledgerContent = Get-Content -Path $ledgerPath -Encoding utf8 -ErrorAction SilentlyContinue
if (-not $ledgerContent) {
    Write-Host "WARNING: Could not read LEDGER.md at $ledgerPath"
    $ledgerContent = ""
}

$scanResult = Run-GuardScan -SuiteFiles $suiteFiles -LedgerContent $ledgerContent
$exitCode = Report-GuardResult -Result $scanResult -Title "GUARD TESTS"

exit $exitCode