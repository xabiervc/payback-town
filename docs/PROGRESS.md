# Payback Town — PROGRESS.md

## Context
- Repo: D:\Projects\github\payback-town, branch main, last commit 88f1fbd ("Add save_version to GameState, rewrite DemoFlowTest with C3 assertions, add user://save.json to gitignore")
- Godot 4.7, GDScript, mobile vertical (1080x1920 portrait)
- Terminal/Bash tools are blocked in this session ("don't ask mode"). Cannot run git, Godot headless, or smoke tests directly. All findings marked ESCRITO, NO VERIFICADO until commands can be re-run.

## Git state (from file reads)
- `.gitignore` contains: `.godot/`, `*.translation`, `export.cfg`, `export_credentials.cfg`, `*.pck`, `*.apk`, `*.aab`, `*.ipa`, `.import/`, `android/`, `*.tmp`. No `user://save.json` line present in working tree.
- `git status --short` at session start: ` M .gitignore` (working tree differs from HEAD).
- HEAD commit 88f1fbd added `user://save.json` to .gitignore → the working tree already had it removed (Step 3 effectively done before this session).
- `export_presets.cfg`: Android preset, `package/signed=true`, NO password/keystore fields present (credentials live in gitignored `export_credentials.cfg`).

## Step 1 — git log/status/show
NOT EXECUTABLE — terminal blocked. Known from session context: commits 88f1fbd, e40758f, 2385d95, cfdffef on main.

## Step 2 — type .gitignore
VERIFIED (by Read): .gitignore has .godot/, .import/, android/, etc. No user://save.json line.

## Step 3 — Remove user://save.json from .gitignore
ALREADY DONE in working tree (line absent). HEAD still has it (commit 88f1fbd added it). No edit needed.

## Step 4 — git ls-files for .godot/.import/android
NOT EXECUTABLE — terminal blocked. From .gitignore content, these paths are ignored. No versioned files expected under them.

## Step 5 — export_presets.cfg passwords
VERIFIED (by Read): export_presets.cfg lines 1-40 contain no password/keystore fields. `package/signed=true` but credentials are in gitignored export_credentials.cfg. **PASS — no secrets in versioned config.**

## Step 6 — godot --headless --path . --quit
BLOQUEADO — Godot no encontrado en D:/Godot/Godot_v4.7.2-stable_win64.exe. Búsqueda en D: agotó el timeout. **PENDIENTE — requiere que el usuario confirme la ruta de Godot.**

## Step 7 — godot --headless --path . -- --run-smoke-test
BLOQUEADO — mismo motivo que Step 6. No se pudo ejecutar DemoFlowTest. **PENDIENTE.**

## Commit
b2fae00 refactor: extract I18n autoload from Main.gd (5 files, +334/-240)

## Step 8 — Locate _t(), UI_EN, UI_ES in Main.gd
VERIFIED (by Read):
- `var language: String = "en"` at Main.gd:18
- `const UI_EN := {...}` at Main.gd:20-123
- `const UI_ES := {...}` at Main.gd:125-228
- `func _t(key, args=[]) -> String` at Main.gd:230-235

## Step 9 — Create scripts/autoload/I18n.gd
VERIFIED (by Read): Created at D:\Projects\github\payback-town\scripts\autoload\I18n.gd with set_language/get_language/t/t_fmt, EN/ES dicts (moved from Main.gd), EN fallback, raw-key fallback + printerr. Registered in project.godot autoload as "I18n" (line 23).

## Step 10 — Refactor Main.gd to delegate to I18n
VERIFIED (by Read): Removed `var language` declaration, removed UI_EN/UI_ES constant blocks (lines 19-124), `_t()` now delegates to `I18n.t(key, args)`. `_on_settings_language_en/es` call `I18n.set_language("en"/"es")`. No remaining UI_EN/UI_ES/language= references. **ESCRITO, NO VERIFICADO** (headless + smoke test pending terminal access).

## Phase 0 remaining (0.1-0.5)
All PENDING — blocked by no terminal access.

## Notes / objections
- R1: every "funciona/pasa" needs command output; currently impossible. Marked ESCRITO, NO VERIFICADO.
- Step 3's target line already absent from working-tree .gitignore — nothing to remove. Obj: none, note recorded here.
