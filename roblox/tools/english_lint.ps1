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
#>

# --- Configuration ---

# Exception files that are allowed to contain Spanish text.
$exceptionFiles = @(
    "roblox/spec/i18n_es.json",
    "roblox/ReplicatedStorage/Payback/I18n/ES.luau"
)

# Common Spanish words that should NOT appear in non-exception files.
$spanishWords = @(
    "hola", "gracias", "porfavor", "adios", "adios", "pormedio",
    "viamente", "obviamente", "evidentemente", "naturalmente",
    "desafortunadamente", "lamentablemente", "afortunadamente",
    "desgraciadamente", "porfavor", "gracias", "conpermiso",
    "conpermiso", "conpermiso", "conpermiso"
)

$asciiMax = 127
$extensions = @("luau", "lua", "json", "md", "ps1")

# --- Helper Functions ---

function Is-SpanishWord($word) {
    $lowerWord = $word.ToLower()
    return $spanishWords -contains $lowerWord
}

function Has-AccentedChars($text) {
    foreach ($char in $text.ToCharArray()) {
        if ([int]$char -ge 128) {
            return $true
        }
    }
    return $false
}

# --- Main Logic ---

$allFiles = Get-ChildItem -Path "." -Recurse -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -match "\.($($extensions -join '|'))$" } |
    Where-Object { $_.FullName -notmatch "\\.git\\" }

$violations = @()
$cleanFiles = @()

foreach ($file in $allFiles) {
    $relativePath = $file.FullName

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

    $fileContent = Get-Content -Path $file.FullName -ErrorAction SilentlyContinue
    if (-not $fileContent) { continue }

    $fileHasViolation = $false
    $fileSpanishLines = @()

    foreach ($line in $fileContent) {
        # Check for non-ASCII characters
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

# --- Results ---

if ($violations.Count -gt 0) {
    Write-Host "=== ENGLISH LINT: VIOLATIONS FOUND ==="
    Write-Host ""
    Write-Host "Found $($violations.Count) file(s) with Spanish text outside the exception."
    Write-Host ""

    foreach ($v in $violations) {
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
    Write-Host "Clean files: $($cleanFiles.Count)"
    Write-Host ""

    exit 1
}
else
{
    Write-Host "=== ENGLISH LINT: CLEAN RUN ==="
    Write-Host "All files are compliant with the English-only policy."
    Write-Host "Exception files (allowed to have Spanish):"
    foreach ($exc in $exceptionFiles) {
        Write-Host "  $exc"
    }
    Write-Host ""
    Write-Host "Clean files: $($cleanFiles.Count)"
    Write-Host ""

    exit 0
}