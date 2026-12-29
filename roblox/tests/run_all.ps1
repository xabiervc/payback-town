# Payback Town test runner wrapper (PowerShell)
# Runs all Luau test suites via Lune and propagates the exit code.
# Usage: powershell -ExecutionPolicy Bypass -File tests/run_all.ps1

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
cd $scriptDir

lune run tests/run_all.luau
$exitCode = $LASTEXITCODE

if ($exitCode -ne 0) {
    Write-Host "TESTS FAILED with exit code $exitCode"
}

exit $exitCode