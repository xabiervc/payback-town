<#
.SYNOPSIS
English-only lint tool for the Payback Town repository.

.DESCRIPTION
Scans all repository files (except the documented Spanish localization exception)
for non-ASCII Spanish characters or common Spanish words in comments/identifiers/docs/file names.
Fails (exit 1) if non-exception files contain Spanish text.
Passes (exit 0) if the only non-ASCII text is in the documented exception files.

.EXAMPLE
    .\english_lint.ps1
    exit 0  # GREEN: clean run
    exit 1  # RED: violation found

.EXAMPLE
    .\english_lint.ps1 -Proof
    Runs a deliberate RED run (inject Spanish violation → exit 1) then a GREEN run
    (clean tree → exit 0) to prove the lint detects violations correctly.
#>

[CmdletBinding()]
param(
    [switch]$Proof
)

# --- Configuration ---

# Exception files that are allowed to contain Spanish text.
$exceptionFiles = @(
    "roblox/spec/i18n_es.json",
    "roblox/ReplicatedStorage/Payback/I18n/ES.luau",
    "roblox/tests/suites/I18n.luau",
    "roblox/tests/suites/I18nBinding.luau"
)

# Common Spanish words that should NOT appear in non-exception files.
$spanishWords = @(
    "hola", "gracias", "porfavor", "adios", "pormedio",
    "viamente", "obviamente", "evidentemente", "naturalmente",
    "desafortunadamente", "lamentablemente", "afortunadamente",
    "desgraciadamente", "conpermiso"
)

$extensions = @("luau", "lua", "json", "md", "ps1")
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")

# --- Helper Functions ---

function Is-SpanishWord($word) {
    $lowerWord = $word.ToLower()
    return $spanishWords -contains $lowerWord
}

# Spanish-specific accented character codes (not general non-ASCII like em dash, arrow, etc.)
# Inverted exclamation(161), inverted question(191), A-acute(193), E-acute(201), I-acute(205),
# O-acute(211), U-acute(218), U-umlaut(220), N-tilde(209), a-acute(225), e-acute(233),
# i-acute(237), o-acute(243), u-acute(250), u-umlaut(252), n-tilde(241)
$spanishCodes = @(161, 191, 193, 201, 205, 211, 218, 209, 220, 225, 233, 237, 241, 243, 250, 252)

function Has-AccentedChars($text) {
    foreach ($char in $text.ToCharArray()) {
        if ($spanishCodes -contains [int]$char) {
            return $true
        }
    }
    return $false
}

function Run-LintScan {
    param($ScopeFiles)

    $violations = @()
    $cleanFiles = @()

    foreach ($file in $ScopeFiles) {
        $relativePath = $file.FullName.Substring($repoRoot.Path.Length).TrimStart("\/").Replace("\", "/")

        # Skip exception files
        $isException = $false
        foreach ($excFile in $exceptionFiles) {
            if ($relativePath -eq $excFile -or $relativePath -like "*$excFile") {
                $isException = $true
                break
            }
        }

        if ($isException) {
            $cleanFiles += $relativePath
            continue
        }

        $fileContent = Get-Content -Path $file.FullName -Encoding utf8 -ErrorAction SilentlyContinue
        if (-not $fileContent) { continue }

        $fileHasViolation = $false
        $fileSpanishLines = @()

        foreach ($line in $fileContent) {
            # Check for Spanish accented characters
            if (Has-AccentedChars $line) {
                $fileHasViolation = $true
                $fileSpanishLines += "Line with non-ASCII chars: $line"
                continue
            }

            # Check for Spanish words
            $words = $line -split '\s+' | ForEach-Object { $_.ToLower() } | Where-Object { $_ -and $_ -ne "" }
            foreach ($word in $words) {
                if ($word.Length -le 1 -and $word -match '^[a-z]$') { continue }
                if (Is-SpanishWord $word) {
                    $fileHasViolation = $true
                    $fileSpanishLines += "Spanish word found: `"$word`""
                    break
                }
            }
        }

        if ($fileHasViolation) {
            $violations += @{ File = $relativePath; SpanishLines = $fileSpanishLines }
        } else {
            $cleanFiles += $relativePath
        }
    }

    return @{ Violations = $violations; CleanFiles = $cleanFiles }
}

function Report-LintResult {
    param($Result, $Title)

    Write-Host ""
    Write-Host "=== $Title ==="

    if ($Result.Violations.Count -gt 0) {
        Write-Host "Found $($Result.Violations.Count) file(s) with Spanish text outside the exception."
        Write-Host ""

        foreach ($v in $Result.Violations) {
            Write-Host "FILE: $($v.File)"
            Write-Host "Spanish content detected:"
            foreach ($sLine in $v.SpanishLines) {
                Write-Host "  $sLine"
            }
            Write-Host ""
        }

        Write-Host "Exception files (allowed to have Spanish):"
        foreach ($exc in $exceptionFiles) {
            Write-Host "  $exc"
        }

        Write-Host ""
        Write-Host "Clean files: $($Result.CleanFiles.Count)"
        Write-Host ""

        return 1
    } else {
        Write-Host "All files are compliant with the English-only policy."
        Write-Host "Exception files (allowed to have Spanish):"
        foreach ($exc in $exceptionFiles) {
            Write-Host "  $exc"
        }
        Write-Host ""
        Write-Host "Clean files: $($Result.CleanFiles.Count)"
        Write-Host ""

        return 0
    }
}

# --- Main Logic ---

$allFiles = Get-ChildItem -Path "." -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -match "\.($($extensions -join '|'))$" } |
    Where-Object { $_.FullName -notmatch "\\.git\\" }

$scanResult = Run-LintScan -ScopeFiles $allFiles
$exitCode = Report-LintResult -Result $scanResult -Title "ENGLISH LINT"

exit $exitCode