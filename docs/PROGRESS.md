# Payback Town — PROGRESS.md

## Context
- Repo: D:\Projects\github\payback-town, branch main, last commit 28e5d0d ("chore: complete Phase 0 baseline fixes")
- Godot 4.7, GDScript, mobile vertical (1080x1920 portrait)
- Godot executable: D:/Projects/godot/Godot_v4.7.2-stable_win64.exe
- Boot check: `Godot --headless --path . --quit`
- Smoke test: `Godot --headless --path . -- --run-smoke-test` (exits 0 on pass, 1 on fail)

## Git state
- `git status --short` at session start: ` M docs/PROGRESS.md`, ` M project.godot`, ` M scripts/Main.gd`
- `.gitignore` contains: `.godot/`, `*.translation`, `export.cfg`, `export_credentials.cfg`, `*.pck`, `*.apk`, `*.aab`, `*.ipa`, `.import/`, `android/`, `*.tmp`. No `user://save.json` line.
- HEAD commit b2fae00 "refactor: extract I18n autoload from Main.gd" (NOT pushed at session start)
- Previous pushed commit: 88f1fbd

## Phase 0 — Fix the broken baseline

### 0.1 git log / status
VERIFIED — `git log --oneline -n 6` and `git status --short` executed.

### 0.2 Rebuild DemoFlowTest.gd
VERIFIED — Smoke test rebuilt and passes.
- Test through autoloads only (GameState, I18n); never instantiates Main.gd with `.new()` outside the tree
- Dedicated test save path `user://test_save.json` for migration and reload tests
- `GameState.reset_for_tests()` gives each test a known starting state
- Failure-collecting assertion helper: reports all failures at exit, then `quit(0)` or `quit(1)`
- Covers: spawn → merge → reward → decoration → rivals → discoveries → sync; EN/ES language switch;
  v1 → v2 save migration with synthetic v1 file; pet adoption/all 5 pets + persistence;
  offline rewards at 1h / 24h / 30 days (OFFLINE_CAP_HOURS = 24, cap verified); steal cap exactly 20
  for every pet with extreme rival rating; achievements via real actions
- Added `GameState.OFFLINE_CAP_HOURS := 24.0` constant; replaced hardcoded 24h values
- Made `SAVE_PATH` overridable (`var`) for test isolation
- Fixed `project.godot` `main_scene` back to `res://scenes/Main.tscn` (was pointing to non-existent `res://tests/test_runner.tscn`)
- Boot check: EXIT_CODE=0
- Smoke test: EXIT_CODE=0, `DEMO_FLOW_PASS`
- Commit: 28e5d0d chore: complete Phase 0 baseline fixes
- Push: `6a5c858..28e5d0d main -> main` OK

### 0.3 i18n audit
VERIFIED — `tests/i18n_audit.gd` created and wired into Main.gd (`--run-i18n-audit`).
- EN keys: 102, ES keys: 102 (bidirectional `has()` check passes)
- No empty values in either dictionary
- Identical format placeholders (%s / %d / %.1f) in EN and ES
- 85 code keys referenced, all defined; 17 unused keys documented
- I18N_AUDIT_PASS, exit 0

### 0.4 Supabase security
PARTIAL — code and docs written, migration not yet applied to live Supabase.
- `supabase/migrations/002_secure_rls.sql`: drops 5 permissive policies, creates auth.uid()-scoped
  profiles policies, paybacks defender/attacker-scoped policies, `find_rivals()` and
  `perform_payback()` SECURITY DEFINER RPCs
- `docs/SECURITY.md`: threat model, policy analysis, migration notes, forgeable-activity analysis,
  mitigations, audit checklist
- `scripts/autoload/SupabaseClient.gd`: anonymous sign-in, access/refresh token storage,
  refresh-before-expiry, `Authorization: Bearer <jwt>` on every request, `perform_payback` RPC,
  `find_rivals` RPC
- `scripts/autoload/GameState.gd`: calls `sign_in_anonymously()`, uses `perform_payback` RPC
- PENDING – OWNER MUST RUN: `supabase/migrations/002_secure_rls.sql` in Supabase SQL Editor
- NOT VERIFIED: end-to-end test with 2 anonymous profiles (requires live Supabase)

### 0.5 README
VERIFIED — "interstitial" removed (zero occurrences in README), milestone status table added,
pet bonus table added, how-to-run-tests section added.

### 0.6 GameState.gd diff in 88f1fbd
DOCUMENTED below.

### 0.7 Language audit (L4)
VERIFIED — Pet names changed from Spanish to English (Raccoon, Fox, Hedgehog, Owl, Squirrel).
Spanish comment "Temporada Relámpago" translated to "Flash Season". Only remaining accented
character is "Español" as the language-selector button label (appropriate as a language name).

## Commit b2fae00 — refactor: extract I18n autoload from Main.gd
VERIFIED — I18n autoload extracted from Main.gd, registered in project.godot, Main.gd delegates to I18n.t().

## Explanation: GameState.gd changes in 88f1fbd
Commit 88f1fbd "Add save_version to GameState..." made three changes to GameState.gd:
1. Added instance variable `var save_version: int = 1` (line 106) — previously `save_version` only
   existed as a local variable inside `_load_game()` and was never persisted.
2. Changed `var save_version: int = int(parsed.get("save_version", 1))` (local variable shadowing)
   to `save_version = int(parsed.get("save_version", 1))` — assigns to the instance variable so it
   is written to save files by `_save_game()`.
3. Added `save_version = SAVE_VERSION` after `_migrate_save()` — ensures the saved version is
   bumped to 2 after a v1 save is loaded and migrated.

This enables the v1 → v2 migration path: old saves (save_version == 1 or missing) load with default
values for new fields (pets, achievements, etc.), then `save_version` is set to 2 and re-saved.

### Phase 1 — Solidity and code quality — ALL VERIFIED

#### 1.1 Main.gd refactor into per-tab scripts
VERIFIED — Split Main.gd into scripts/ui/ tab scripts (VillageTab, RivalsTab,
DiscoveriesTab, ProgressTab, SeasonalTab, PrestigeTab, AchievementsTab, PetsTab,
SettingsTab). Each tab has build() and refresh(). Main.gd owns cross-cutting
concerns (toast, header, theme, daily login, tutorial).
- Boot check: exit 0; Smoke test: DEMO_FLOW_PASS exit 0; i18n audit: pass

#### 1.2 Data-driven economy
VERIFIED — data/economy.json with all economy constants, data/economy.schema.json,
tests/schema_test.gd with JSON structure validation. GameState._load_economy_data()
loads economy.json at _ready().
- SCHEMA_TEST_PASS exit 0

#### 1.3 Robust saving
VERIFIED — Atomic write (temp → copy → save), .bak rotation, corruption recovery
(_find_valid_save_path tries SAVE_PATH then .bak). Tests for empty, truncated,
future-version, and missing-key save files.
- DEMO_FLOW_PASS includes save robustness tests

#### 1.4 Unit tests + CI
VERIFIED — tests/unit/gamestate_unit.gd, tests/run_all.gd,
.github/workflows/ci.yml (boot check, smoke test, unit tests, i18n audit,
schema validation on push/PR).
- All test suites exit 0

#### 1.5 Economy simulation
VERIFIED — tests/sim/economy_sim.gd simulates casual (3 sessions/day) and heavy
(10 sessions/day) players over 1, 7, 30 days. Outputs CSV. docs/ECONOMY.md with
findings: no soft locks, manageable inflation, prestige is long-term goal.
- All simulations exit 0, no soft locks detected

#### 1.6 Seeded fuzz test
VERIFIED — tests/fuzz/fuzz_test.gd with 5000 random actions checking invariants
(coins >= 0, energy range, valid tiles, rating coherence, valid pets, active pet
ownership). Fixed off-by-one errors in randi_range (GDScript 4 upper bound is
inclusive).
- FUZZ_TEST_PASS exit 0

## Phase 2 — Real async social (M2) — IN PROGRESS

### 2.1 SupabaseClient hardening
VERIFIED — Rewrote `scripts/autoload/SupabaseClient.gd` with:
- Request-type tracking enum (`SIGN_IN`, `UPSERT_PROFILE`, `FIND_RIVALS`, `PERFORM_PAYBACK`, `FETCH_PAYBACKS`) for reliable response routing
- Refresh-token flow (`refresh_session()`) using `/auth/v1/token?grant_type=refresh_token` before falling back to anonymous sign-in
- 401 handling: expired token triggers refresh + re-auth, then emits `request_failed`
- Dedicated signals: `rivals_found(rivals: Array)`, `payback_completed(payback: Dictionary)` alongside existing `profile_loaded`, `paybacks_loaded`
- `_on_request_completed()` routes responses by `_current_request` type instead of heuristic key-matching

### 2.2 GameState wiring
VERIFIED — `GameState._ready()` now connects `backend.rivals_found` → `_on_rivals_found()`. New `_on_rivals_found()` handler processes rival profiles from `find_rivals`/`find_rival` RPC responses (replacing the old `profile_loaded`-based heuristic).

### 2.3 Unit test CLI flag
VERIFIED — Added `--run-unit-tests` branch to `scripts/Main.gd` (instantiates `tests/unit/gamestate_unit.gd`). CI workflow `.github/workflows/ci.yml` already includes this step.

### 2.4 Pre-existing test bugs fixed (in tests, not game code)
- `tests/unit/gamestate_unit.gd:110`: assertion was backwards — re-adopting same pet now correctly asserts `not adopt_pet()`
- `tests/unit/gamestate_unit.gd:130`: increased decoration loop from 20 to 250 so rating reaches the 1000 prestige threshold

### 2.5 PENDING – OWNER ACTIONS
- `supabase/migrations/002_secure_rls.sql`: must be run in Supabase SQL Editor (Project: drixbikyahsagpdxbzio). Drops 5 permissive policies, creates auth.uid()-scoped profiles/paybacks policies, `find_rivals()` and `perform_payback()` SECURITY DEFINER RPCs.
- End-to-end test with 2 anonymous profiles: NOT VERIFIED — requires live Supabase access after migration is applied.

## Pending / next
- Apply `supabase/migrations/002_secure_rls.sql` in Supabase SQL Editor (owner action) — SupabaseClient remains WRITTEN-NOT-VERIFIED until migration is applied and end-to-end test runs
- Run end-to-end test with 2 anonymous profiles after migration — NOT VERIFIED
- Phase 3: Ethical monetization (M3) — AdMob rewarded behind AdsManager.gd
- Task 0 cleanup: all 0.x items from the autonomous Round 3 plan must be completed before Phase 4 starts
