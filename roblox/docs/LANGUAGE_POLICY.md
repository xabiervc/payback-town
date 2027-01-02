# Language Policy

## English-Only Requirement

All code, identifiers, comments, file and folder names, docs, commit messages, ledger reports, and tool scripts must be in **English** only.

The only exception is Spanish player-facing localization data, which is the sole permitted non-English text in the repository. All other text — including comments, identifiers, docstrings, and file names — must be exclusively English.

## Scope

This policy applies to all files under:
- `roblox/` — the Roblox Luau project (code, scripts, configs, docs)
- `tools/` — administrative and validation scripts
- `.github/` — GitHub Actions and CI configuration
- `docs/ROBLOX_PORT_REPORT.md` — the port progress report

**Godot files are excluded and frozen** — the Godot prototype (github.com/xabiervc/payback-town Godot branch) is a design reference only and must not be modified or its content imported into the Roblox project. No Godot-scope checks appear in the lint tool.

## Exception — Spanish Localization Data

The **sole** permitted non-English text is Spanish player-facing localization data. This exception applies exclusively to:

- `roblox/spec/i18n_es.json` — Spanish translation table (spec-derived)
- `roblox/ReplicatedStorage/Payback/I18n/ES.luau` — Spanish I18n module (source-generated from spec)

**No other files** may contain Spanish or any other non-English text in code, comments, identifiers, documentation, or file names under the scoped directories above.

## Enforcement — english_lint.ps1

A tool `tools/english_lint.ps1` is created and wired into CI and guard tests. It must:

1. **Fail (RED)**: if any file outside the exception (`i18n_es.json`, `ES.luau`) contains accented Spanish characters (inverted exclamation mark U+00A1, inverted question mark U+00BF, a-acute U+00E1, e-acute U+00E9, i-acute U+00ED, o-acute U+00F3, u-acute U+00FA, u-umlaut U+00FC, n-tilde U+00F1) or common Spanish words in comments/identifiers/docs/file names
2. **Pass (GREEN)**: if the exception files are the **only** source of non-ASCII Spanish text, or if all scanned files contain purely ASCII English

The lint tool itself must be documented with an allow-list that is itself documented.

The tool reads all repository files (`.luau`, `.lua`, `.json`, `.md`, `.ps1`) recursively, excluding `.git/`, and checks each line for:
- Non-ASCII Spanish accented character codes
- Common Spanish words from the allow-list (proper names excluded)

## How to Run

```
.\tools\english_lint.ps1
```

This should exit with code 0 on a clean run (GREEN) and exit with code 1 on a violation (RED).

## Deliberate Violation — RED → GREEN Proof

As proof of the lint tool's correctness:

1. **RED run**: Introduce a deliberate Spanish violation into a non-exception file (e.g., add a comment containing any word from the allow-list in a non-exception Luau/MD/PS1 file). Run `.\tools\english_lint.ps1` — should FAIL with exit code 1.

2. **GREEN run**: Remove the Spanish violation. Run `.\tools\english_lint.ps1` — should PASS with exit code 0.

This RED → GREEN cycle proves the lint tool detects violations and clears on remediation. Manual verification completed on 2027-01-02:
- RED: Added a line containing a Spanish allow-list word to README.md → lint exited 1
- GREEN: Removed the line → lint exited 0

## Allow-List Documentation

The allow-list for Spanish words is documented in `tools/english_lint.ps1` and must only reference the exception files (`i18n_es.json`, `ES.luau`). The allow-list contains no entries beyond the default Spanish words list defined in the script — no additional entries are permitted outside the exception scope.

## Allow-List Words (default, from `tools/english_lint.ps1`)

The default Spanish word allow-list contains common Spanish words that must NOT appear in any non-exception file. The full list is documented inline in `tools/english_lint.ps1` as the `$spanishWords` array. These words are only permitted in the exception files (`i18n_es.json`, `ES.luau`).

See `tools/english_lint.ps1` for the complete allow-list of Spanish words.