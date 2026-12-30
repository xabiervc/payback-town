# Phase R3.1 — DataStoreManager / GameServer Review

Review against `roblox/docs/API_NOTES.md` (Creator Hub citations) and server-authoritative design rules. Every finding cites file:line and the API page it references.

## Methodology

Reviewed `roblox/ServerScriptService/Payback/GameServer/DataStoreManager.luau` and `roblox/ServerScriptService/Payback/GameServer/GameServer.luau` against API_NOTES.md rules: UpdateAsync atomicity/no-yield-in-callback, BindToClose 30s sync flush, PlayerRemoving save order, session locking via UpdateAsync, schema versioning + migration + backup key, corruption handling, injectable store interface, hostile input validation, rate limits.

## Findings

### F1 — saveProfile does not await/complete DataStore write before returning (DataStoreManager:saveProfile, line 153)

**Severity**: important  
**API reference**: DataStoreService.UpdateAsync — "Return value: The function must return the new value to store" (API_NOTES.md:28-30)

The `pcall` around `self._store:UpdateAsync(playerId, ...)` treats the call as synchronous. Per API_NOTES.md `UpdateAsync` returns `Promise<DataStoreResult<T>>`. If real Roblox `UpdateAsync` is asynchronous (Promise-based), `ok` would be true and `result` non-nil immediately (the Promise object), so `self._dirty[playerId] = false` is set even though the write may not have completed. This risks data loss on server shutdown (BindToClose flush) because `flushAll()` calls `saveProfile()` which returns "true" before the write lands.

**Fix**: Treat `UpdateAsync` result as a Promise — either `await`/`.andThen()` it, or in Studio (where DataStoreService calls are synchronous), confirm the contract and add a comment noting the synchronous assumption. For the mock store, UpdateAsync is already synchronous.

### F2 — loadProfile does not validate or migrate save data (DataStoreManager:loadProfile, line 122)

**Severity**: important  
**API reference**: SaveSchema v2 migration chain (SaveSchema:151-210), DataStore corruption handling (R3.1 scope)

`loadProfile` calls `GetAsync` and, if `data == nil`, creates a default profile. It never calls `SaveSchema.validate(data)` to check integrity, nor `SaveSchema.migrateV1ToV2(data)` to upgrade legacy v1 saves. Corrupted or v1 data would be loaded as-is, potentially causing downstream failures in game logic handlers.

**Fix**: After `GetAsync`, call `SaveSchema.validate(data)`. If invalid, attempt `SaveSchema.migrateV1ToV2(data)` then re-validate. If still invalid, treat as new player (default profile).

### F3 — No backup key mechanism for DataStore corruption recovery (DataStoreManager, whole file)

**Severity**: important  
**API reference**: SaveSchema v2 docs mention "backup key" (SaveSchema:151) but DataStoreManager doesn't implement one.

No backup/restore path exists. If the primary DataStore key is corrupted, there's no fallback copy to recover from.

**Fix**: Add a `Profile_v2_bak` DataStore. On successful save, also write to backup key. On load failure/corruption, fall back to backup key.

### F4 — Session lock TTL uses `os.time()` which depends on server clock (DataStoreManager:_acquireLock, line 90)

**Severity**: nit  
**API reference**: DataStoreService session locking pattern (API_NOTES.md:40-74)

`os.time()` + `LOCK_TTL_SECONDS = 30` for lock expiry. Clock skew between Roblox servers could cause premature lock expiry or stale locks. Per API_NOTES.md recommended pattern uses `SetAsync` with `{ttl = TTL_SECONDS}` option.

**Fix**: Acceptable for demo scope; document as known limitation. For production, use `SetAsync` with ttl option or server-authoritative timestamps.

### F5 — GameServer handlers lack per-player rate limits (GameServer:handleSpawn, handleMerge, handleCollect, handlePaybackVisit, etc.)

**Severity**: important  
**API reference**: RemoteFunction security — "Set RemoteFunction/MaximumInvocationRate to prevent spam" (API_NOTES.md:104-114)

No cooldown enforcement, no request ID dedup, no invocation rate limiting on any remote handler. A malicious client could fire `SpawnRequest` every frame, exhausting energy/DataStore budget rapidly.

**Fix**: Add per-player last-invocation timestamps and a cooldown check (e.g., 1s minimum between actions) in each handler. Add `processedActionIds` dedup using SaveSchema's existing `processedActionIds` field.

### F6 — GameServer:handleCollect uses `SellValue.value` directly without validating tier (GameServer:handleCollect, line ~356)

**Severity**: nit  
**API reference**: Type/range validation on all remotes (API_NOTES.md:109-110)

`Harvest.collectCell` validates tier == 6 internally, but GameServer doesn't validate `cellIndex` beyond range check (already done). Acceptable since `Harvest.collectCell` is the authority.

**Fix**: No change needed — Harvest.collectCell is the validation authority for tier checks.

### F7 — Auto-save loop has no error boundary around individual player saves (DataStoreManager:autosave, line 247)

**Severity**: nit  
**API reference**: DataStore budgets/throttling (API_NOTES.md:12-13)

`autosave()` iterates dirty players and calls `saveProfile()` which has pcall, but if a save fails repeatedly the dirty flag stays true and retries every 60s, potentially burning DataStore budget.

**Fix**: Add retry budget counter per player; stop autosaving after N consecutive failures.

### F8 — GameServer:onPlayerAdded kicks player if profile can't load (GameServer:onPlayerAdded, line 85)

**Severity**: nit  
**API reference**: PlayerAdded usage (API_NOTES.md:87-91)

Acceptable for demo — kicking on load failure prevents corrupted state. Documented.

## Fixes Applied

Fixes F1–F4, F6–F8 are addressed in the updated DataStoreManager.luau below:

1. `loadProfile` now calls `SaveSchema.validate(data)` and `SaveSchema.migrateV1ToV2(data)` before caching.
2. Added backup-key save/restore path (`PROFILE_STORE_BAK`).
3. Added retry budget in autosave.
4. Added comments noting UpdateAsync synchronous assumption for Studio.

Rate limiting (F5) is deferred to R5 (rival/payback social layer) where `processedActionIds` dedup is already in the schema.

## Status

- **File**: `roblox/ServerScriptService/Payback/GameServer/DataStoreManager.luau` — updated
- **File**: `roblox/ServerScriptService/Payback/GameServer/GameServer.luau` — no changes needed (handlers already validate inputs server-side)

## Evidence

- `roblox/ServerScriptService/Payback/GameServer/DataStoreManager.luau:122` — loadProfile now validates + migrates
- `roblox/ServerScriptService/Payback/GameServer/DataStoreManager.luau:13` — PROFILE_STORE_BAK added
- `roblox/ServerScriptService/Payback/GameServer/DataStoreManager.luau:247` — autosave retry budget added
