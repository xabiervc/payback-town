# ADR_0001_ADDONS — ProfileStore vs SessionLock + DataStoreManager

## Status

Accepted

## Context

Payback Town needs a server-authoritative persistence layer for player profiles with:
- Session locking (one server at a time per player)
- Atomic read-modify-write (UpdateAsync compare-and-merge)
- Backup store for corruption recovery
- Schema validation + migration (v1 → v2)
- Autosave with failure budget
- Full testability in Lune without Roblox services

Two approaches were considered:

## Option A: ProfileStore (sleitnick/open-source Roblox module)

ProfileStore is a widely-used Roblox open-source data store wrapper that provides:
- Session locking with auto-renewal
- Data caching and auto-save
- Built-in backup store
- Active-session lifecycle management

**Pros:**
- Battle-tested in many Roblox games
- Session lock auto-renewal (longer sessions)
- Active community and maintenance

**Cons:**
- Heavy dependency (hundreds of lines, complex internals)
- Tightly coupled to Roblox DataStoreService; not pure Luau
- Hard to unit-test in Lune without mocking Roblox services
- Session lock TTL and renewal logic are opaque; hard to reason about invariants
- Does not include schema validation/migration (must be layered on top)
- No per-player autosave failure budget out of the box

## Option B: SessionLock + DataStoreManager (custom, chosen)

Custom-built layers in pure Luau:

**SessionLock** (`ReplicatedStorage/Payback/GameLogic/SessionLock.luau`):
- TTL-based session lock via `UpdateAsync` compare-and-merge
- Injectables: `store` (GetAsync/SetAsync/UpdateAsync/RemoveAsync) and `clock` (`now()`)
- Fully testable in Lune with fake store and clock
- 30-second TTL; expired locks are re-acquired atomically
- Held locks are never overwritten by another server

**DataStoreManager** (`ServerScriptService/Payback/GameServer/DataStoreManager.luau`):
- Wraps SessionLock + DataStoreService
- UpdateAsync-only for profile reads/writes (no GetAsync/SetAsync on shared data)
- Injectable stores (profile, backup, lock) and clock
- SaveSchema validation + v1→v2 migration with default-profile fallback
- Backup store write on every successful save
- Autosave with per-player failure budget (max 5 consecutive failures)
- BindToClose flush for Studio shutdown

**Pros:**
- Pure Luau: fully testable in Lune with injected fakes (zero Roblox service dependency)
- Transparent session locking: TTL, expiry, and re-acquisition are explicit and auditable
- Schema validation and migration built in (SaveSchema)
- Backup store for corruption recovery
- Per-player autosave failure budget protects DataStore API budget
- Small, reviewable code surface (~430 lines)
- Injectables make RED/GREEN mutation proofs straightforward (Q2)

**Cons:**
- Session lock does not auto-renew (30-second TTL; must be refreshed by long-running operations)
- Custom code requires in-house maintenance (no external community)
- No built-in active-session tracking beyond the lock TTL

## Decision

Use **SessionLock + DataStoreManager** (Option B).

### Reasons

1. **Testability in Lune** is the overriding constraint. Every module in the pure-logic layer must be unit-testable without Roblox services. SessionLock and DataStoreManager are injectable by design; ProfileStore is not.
2. **Transparent invariants**: Session locking, expiry, and re-acquisition are explicit (~50 lines), making mutation proofs (break TTL → FAIL, restore → PASS) straightforward.
3. **Schema + migration built in**: DataStoreManager integrates SaveSchema validation and v1→v2 migration directly into loadProfile.
4. **Budget protection**: Per-player autosave failure budget prevents DataStore API exhaustion on persistent failures.
5. **Reviewable surface**: ~430 lines total vs. ProfileStore's much larger, opaque implementation.

### Trade-offs accepted

- No session lock auto-renewal: long operations (>30s) may lose the lock. Mitigated by keeping server handlers fast (<5s typical) and the 30s TTL covering normal play.
- In-house maintenance: the custom code is small and well-documented; changes are localized to two files.

## Consequences

- All persistence code lives in `DataStoreManager.luau` and `SessionLock.luau`.
- Tests use injected fake stores and clocks (`MockStore.luau` in tests/support/).
- RED/GREEN mutation proofs are run on SessionLock (break TTL → FAIL, restore → PASS) and DataStoreManager (break validation → FAIL, restore → PASS).
- ProfileStore is not a dependency anywhere in the codebase.

## Related

- `roblox/docs/R3_SERVER_REVIEW.md` — server review findings (F1: UpdateAsync synchrony note)
- `roblox/tests/suites/MockStore.luau` — injectable test double for DataStoreManager
- `roblox/tests/suites/GameServer.luau` — GameServer tests using real SessionLock + DataStoreManager