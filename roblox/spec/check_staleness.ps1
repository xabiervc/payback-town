<#
Roblox Spec Staleness Check
Compares roblox/spec/*.json against generated Luau modules.
Fails (exit non-zero) if any spec value differs from Luau module.
#>

$ErrorActionPreference = "Stop"
$RobloxRoot = "D:/Projects/github/payback-town/roblox"

function Read-Json($Path) {
    Get-Content -Path $Path -Raw | ConvertFrom-Json
}

$errors = @()

# =========================================================
# 1. EconomyConfig.luau vs spec/economy.json
# =========================================================
$specPath = Join-Path $RobloxRoot "spec/economy.json"
$configPath = Join-Path $RobloxRoot "ReplicatedStorage/Payback/Config/EconomyConfig.luau"

if (-not (Test-Path $specPath)) { Write-Host "MISSING: $specPath"; exit 1 }
if (-not (Test-Path $configPath)) { Write-Host "MISSING: $configPath"; exit 1 }

$spec = Read-Json $specPath
$configContent = Get-Content -Path $configPath -Raw

# Check that each expected key=value exists as a substring in the Luau file
function Ensure-LuauValue($content, $key, $expected) {
    $expectedStr = "" + $expected
    # The Luau file contains lines like "key = value" possibly with trailing comma
    # Check for both "value" and "value," (with trailing comma)
    if ($content -notmatch ("(" + [regex]::Escape($key) + " = " + [regex]::Escape($expectedStr) + ")") ) {
        # Try with trailing comma
        $pattern2 = "(" + [regex]::Escape($key) + " = " + [regex]::Escape($expectedStr) + "),"
        if ($content -notmatch $pattern2) {
            Write-Host "STALE: EconomyConfig.$key != $expected"
            $errors += "EconomyConfig.$key"
        }
    }
}

# Grid
Ensure-LuauValue $configContent "rows" $spec.grid.rows
Ensure-LuauValue $configContent "cols" $spec.grid.cols
Ensure-LuauValue $configContent "maxTier" $spec.grid.max_tier
Ensure-LuauValue $configContent "cellSize" $spec.grid.cell_size

# Spawn
Ensure-LuauValue $configContent "energyMax" $spec.spawn.energy_max
Ensure-LuauValue $configContent "regenSeconds" $spec.spawn.regen_seconds
Ensure-LuauValue $configContent "comboWindowSeconds" $spec.spawn.combo_window_seconds

# Caps
Ensure-LuauValue $configContent "stealMin" $spec.caps.steal_min
Ensure-LuauValue $configContent "stealMax" $spec.caps.steal_max

# Tier 6 exists
if ($configContent -notmatch "tier = 6") { Write-Host "STALE: EconomyConfig missing tier 6"; $errors += "tiers[6]" }
if ($configContent -notmatch "sellValue = 144") { Write-Host "STALE: EconomyConfig tier 6 sellValue != 144"; $errors += "tiers[6].sellValue" }

# Decoration count: 6 entries, each starts with "{ name = "
# Count lines that are "{ name = "
$decoLines = @($configContent -split "`n" | Where-Object { $_ -match "^\s*\{ name = " })
if ($decoLines.Count -ne 6) { Write-Host "STALE: EconomyConfig has $decoLines.Count decoration entries, expected 6"; $errors += "decorations.count" }

# Pet count: 5 entries, each with "{ id = "
$petLines = @($configContent -split "`n" | Where-Object { $_ -match "^\s*\{ id = " })
if ($petLines.Count -ne 5) { Write-Host "STALE: EconomyConfig has $petLines.Count pet entries, expected 5"; $errors += "pets.count" }

# =========================================================
# 2. EN.luau vs spec/i18n_en.json - key presence check
# =========================================================
$specEnPath = Join-Path $RobloxRoot "spec/i18n_en.json"
$enPath = Join-Path $RobloxRoot "ReplicatedStorage/Payback/I18n/EN.luau"

if (-not (Test-Path $specEnPath)) { Write-Host "MISSING: $specEnPath"; exit 1 }
if (-not (Test-Path $enPath)) { Write-Host "MISSING: $enPath"; exit 1 }

$specEn = Read-Json $specEnPath
$enContent = Get-Content -Path $enPath -Raw

$enSpecKeys = @($specEn | Get-Member -MemberType NoteProperty | Select-Object -ExpandProperty Name)
foreach ($key in $enSpecKeys) {
    $searchKey = 'EN["' + $key + '"]'
    if ($enContent -notlike "*" + $searchKey + "*") {
        Write-Host "STALE: EN missing key '$key'"
        $errors += "EN.$key"
    }
}

# =========================================================
# 3. ES.luau vs spec/i18n_es.json - key presence check
# =========================================================
$specEsPath = Join-Path $RobloxRoot "spec/i18n_es.json"
$esPath = Join-Path $RobloxRoot "ReplicatedStorage/Payback/I18n/ES.luau"

if (-not (Test-Path $specEsPath)) { Write-Host "MISSING: $specEsPath"; exit 1 }
if (-not (Test-Path $esPath)) { Write-Host "MISSING: $esPath"; exit 1 }

$specEs = Read-Json $specEsPath
$esContent = Get-Content -Path $esPath -Raw

$esSpecKeys = @($specEs | Get-Member -MemberType NoteProperty | Select-Object -ExpandProperty Name)
foreach ($key in $esSpecKeys) {
    $searchKey = 'ES["' + $key + '"]'
    if ($esContent -notlike "*" + $searchKey + "*") {
        Write-Host "STALE: ES missing key '$key'"
        $errors += "ES.$key"
    }
}

# =========================================================
# Result
# =========================================================
if ($errors.Count -gt 0) {
    Write-Host "STALENESS CHECK FAILED: $($errors.Count) discrepancy(s): $($errors -join ", ")"
    exit 1
}
else {
    Write-Host "Staleness check passed: all Luau modules match spec files."
    exit 0
}