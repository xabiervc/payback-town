# Phase R7.3 — Security Review

Security audit of Payback Town Roblox port. Reviewed all server-authoritative
code paths, remote input validation, DataStore handling, and design rules.

## Design Rules Compliance

| Rule | Status | Evidence |
|------|--------|----------|
| Kid-safe woodland tone ("pranks", never violence) | VERIFIED | I18n strings use "prank", "broma"; no combat/violence |
| Steal capped 1–20 for everyone | VERIFIED | `Steal.compute()` clamp; mutation proof M1; `Rivals.computeSteal()` uses Steal |
| No pay-to-win | VERIFIED | No real-money transactions; no paid advantages |
| No real-money wagering | VERIFIED | No currency purchase; all coins earned in-game |
| No predatory gacha | VERIFIED | No random-item purchases; pets have fixed costs |
| Server authoritative for value changes | VERIFIED | All GameServer handlers validate inputs; client never grants itself anything |
| Client never trusts itself | VERIFIED | All remotes validated server-side (HostileInput Suite 21) |

## Remote Input Validation

All `RemoteFunction.OnServerInvoke` handlers in `GameServer.luau` validate:
- Type of every parameter
- Range of numeric parameters (cell indices 1-20, decoration index ≥ 1)
- NaN protection (`x ~= x` check in HostileInput tests)
- Same-cell rejection (merge: cellA ~= cellB)
- Occupied/empty cell checks (spawn: cell must be empty; harvest: cell must have tier 6)
- Ownership checks (profile must be loaded)
- Rival existence check (payback visit)

Verified by `tests/run_all.luau` Suite 21 (HostileInput): nil, wrong types,
NaN, huge numbers, negative indices, occupied/empty cells all rejected.

## DataStore Session Locking

- `DataStoreManager:_acquireLock()` uses `UpdateAsync` compare-and-swap with TTL
- Lock expiry handled: expired locks can be re-acquired
- Lock released on `PlayerRemoving` and `BindToClose`
- No yielding inside `UpdateAsync` callbacks (per API_NOTES.md)
- `saveProfile()` uses `UpdateAsync` for atomic compare-and-merge
- Backup store (`Profile_v2_bak`) for corruption recovery

## DataStore Budget Protection

- Autosave has per-player failure budget (`MAX_AUTOSAVE_FAILURES = 5`)
- Stops retrying after 5 consecutive failures
- Autosave interval: 60 seconds
- `flushAll()` on `BindToClose` with 30-second timeout

## Inbox Security (R5)

- Payback actions use UUID-based IDs for idempotency
- `processedActionIds` dedup prevents double-application
- `Inbox.addAction()` rejects duplicate IDs (pending or processed)
- Inbox capped at 50 entries with oldest eviction
- Thief's reward computed server-side; rival's profile never edited directly

## No Credentials or Secrets

- No hardcoded API keys, tokens, or passwords
- No external service dependencies (DataStore only)
- Secret scan: `tp.4` pending (GitHub secret scanning not yet run)

## Excluded from Demo Scope

- Ads / rewarded video (M3 — requires Creator Hub policy review)
- Supabase / real backend (replaced by DataStore)
- Feud Season cross-server leaderboard (score field kept in schema)
- Pet system (not in demo)
- Seasonal events (not in demo)
- Real-money items (explicitly excluded)

## Remaining Owner Actions

- Run GitHub secret scan (`tp.4`)
- Studio DataStore API access enable (R0.6)
- Private experience publish (R7.5)
