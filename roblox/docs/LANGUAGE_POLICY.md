# Language Policy

## English-Only Requirement

All code, identifiers, comments, file and folder names, docs, commit messages, ledger reports, and tool scripts must be in **English** only.

## Exception — Spanish Localization Data

The **only** allowed non-English text is Spanish player-facing localization data, which must contain **nothing but** player-facing strings. This exception applies exclusively to:

- `roblox/spec/i18n_es.json` — Spanish translation table
- `roblox/ReplicatedStorage/Payback/I18n/ES.luau` — Spanish I18n module
- Spanish store text (any `.txt` or `.json` files in the store configuration)

**No other files** may contain Spanish or any other non-English text in code, comments, identifiers, or documentation.

## Enforcement — english_lint.ps1

A tool `tools/english_lint.ps1` must be created and wired into CI and guard tests. It must:

1. **Fail (RED)**: if any file outside the exception (`i18n_es.json`, `ES.luau`, Spanish store text) contains accented Spanish characters or common Spanish words in comments/identifiers/docs/file names
2. **Pass (GREEN)**: if the exception files are the **only** source of non-ASCII text, or if all files are purely ASCII English

The lint tool itself must be documented with an allow-list that is itself documented.

## How to Run

```
.\tools\english_lint.ps1
```

This should exit with code 0 on a clean run (GREEN) and exit with code 1 on a violation (RED).

## Deliberate Violation — RED → GREEN Proof

As proof of the lint tool:
1. Introduce a deliberate Spanish word into a non-exception file (e.g., add `// hola` comment to a Luau file)
2. Run `.\tools\english_lint.ps1` — should FAIL (exit 1)
3. Remove the Spanish word
4. Run `.\tools\english_lint.ps1` — should PASS (exit 0)

This RED → GREEN cycle proves the lint tool works correctly.

## Allow-List Documentation

The allow-list for Spanish words must be documented in `tools/english_lint.ps1` and must only reference the exception files. No other allow-list entries are permitted.