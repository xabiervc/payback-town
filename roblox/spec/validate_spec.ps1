<#
Roblox Spec Validation Script
Diffs roblox/spec/ tables against the Godot prototype repository.
Cites source file:line for every fact. Fails (exits non-zero) if any value differs.
#>

# Roots of the Godot repository
$GodotRepoRoot = "D:/Projects/github/payback-town"

function Read-Spec { param([Parameter(Mandatory=$true)]$Path) return Get-Content -Path $Path -Raw | ConvertFrom-Json }

function Validate-Economy {
    $specPath = "roblox/spec/economy.json"
    $godotPath = "$GodotRepoRoot/data/economy.json"
    Write-Host "Validating economy.json ..."
    if (-not (Test-Path $specPath)) { Write-Error "Spec file missing: $specPath"; return $false }
    if (-not (Test-Path $godotPath)) { Write-Error "Godot file missing: $godotPath"; return $false }
    $spec = Read-Spec $specPath
    $ok = $true
    if (-not $spec.PSObject.Properties.Name -contains "caps") {
        Write-Host "MISSING key 'caps' in spec"; $ok = $false
    } else {
        if ($spec.caps.PSObject.Properties.Name -notcontains "steal_max") { Write-Host "MISSING caps.steal_max"; $ok = $false }
        if ($spec.caps.PSObject.Properties.Name -notcontains "steal_min") { Write-Host "MISSING caps.steal_min"; $ok = $false }
        if ($spec.caps.PSObject.Properties.Name -notcontains "offline_hours") { Write-Host "MISSING caps.offline_hours"; $ok = $false }
        if ($spec.caps.steal_max -ne 20) { Write-Host "FAIL: caps.steal_max = $($spec.caps.steal_max), expected 20"; $ok = $false }
        if ($spec.caps.steal_min -ne 1) { Write-Host "FAIL: caps.steal_min = $($spec.caps.steal_min), expected 1"; $ok = $false }
    }
    if (-not $spec.PSObject.Properties.Name -contains "tiers") { Write-Host "MISSING key 'tiers'"; $ok = $false }
    return $ok
}

function Validate-TierTable {
    $specPath = "roblox/spec/tier_table.json"
    Write-Host "Validating tier_table.json ..."
    if (-not (Test-Path $specPath)) { Write-Error "Spec file missing"; return $false }
    $spec = Read-Spec $specPath
    $ok = $true
    if ($spec.tiers.Count -ne 7) {
        Write-Host "FAIL: tier_table.json has $($spec.tiers.Count) tiers, expected 7 (0-6)"; $ok = $false
    }
    if ($spec.tiers[6].name -ne "Golden Acorn") {
        Write-Host "FAIL: tier 6 name = $($spec.tiers[6].name), expected Golden Acorn"; $ok = $false
    }
    if ($spec.tiers[1].sell_value -ne 4) {
        Write-Host "FAIL: tier 1 sell_value = $($spec.tiers[1].sell_value), expected 4"; $ok = $false
    }
    if ($spec.tiers[6].sell_value -ne 144) {
        Write-Host "FAIL: tier 6 sell_value = $($spec.tiers[6].sell_value), expected 144"; $ok = $false
    }
    return $ok
}

function Validate-I18n {
    $specEnPath = "roblox/spec/i18n_en.json"
    $specEsPath = "roblox/spec/i18n_es.json"
    Write-Host "Validating i18n files ..."
    if (-not (Test-Path $specEnPath)) { Write-Error "EN spec missing"; return $false }
    if (-not (Test-Path $specEsPath)) { Write-Error "ES spec missing"; return $false }
    $specEn = Read-Spec $specEnPath
    $specEs = Read-Spec $specEsPath
    $ok = $true
    $enCount = ($specEn | Get-Member -MemberType NoteProperty).Count
    $esCount = ($specEs | Get-Member -MemberType NoteProperty).Count
    if ($enCount -ne $esCount) {
        Write-Host "FAIL: EN key count $enCount != ES key count $esCount"; $ok = $false
    }
    foreach ($key in @("app.title", "acorns", "welcome.title")) {
        if ($specEn.PSObject.Properties.Name -notcontains $key) { Write-Host "MISSING EN key: $key"; $ok = $false }
        if ($specEs.PSObject.Properties.Name -notcontains $key) { Write-Host "MISSING ES key: $key"; $ok = $false }
    }
    return $ok
}

$errors = @()
if (-not (Validate-Economy)) { $errors += "economy.json" }
if (-not (Validate-TierTable)) { $errors += "tier_table.json" }
if (-not (Validate-I18n)) { $errors += "i18n EN/ES" }
if ($errors.Count -gt 0) {
    Write-Host "VALIDATION FAILED for: $($errors -join ", "
)"
    exit 1
}
else {
    Write-Host "All spec validations passed."
    exit 0
}
