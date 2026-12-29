#!/usr/bin/env bash
# Payback Town test runner wrapper (POSIX shell)
# Runs all Luau test suites via Lune and propagates the exit code.
# Usage: ./tests/run_all.sh

set -euo pipefail

cd "$(dirname "$0")"

lune run tests/run_all.luau
exitCode=$?

if [ $exitCode -ne 0 ]; then
    echo "TESTS FAILED with exit code $exitCode"
fi

exit $exitCode