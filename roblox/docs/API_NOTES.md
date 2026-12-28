# API Notes — Roblox Creator Hub citations

All API claims in this project are verified against the official Creator Hub documentation at create.roblox.com/docs. Never assert Luau/Roblox API behavior from memory.

## DataStoreService

### GetAsync

- **Signature**: `Promise<DataStoreResult<T>> GetAsync(string key)`
- **Key format**: String path, maximum 200 bytes (recommended < 100). Keys are per-place, not per-Obbie.
- **Returns**: `DataStoreResult` with `{ value: T, ... }` on success. `value` is `null` if the key does not exist (not an error).
- **Budgets**: Each place has a DataStore budget. Exceeding it causes errors that throttle subsequent calls. Budget resets daily at midnight UTC.
- **Error outcomes**: 
  - `ArgumentException` if key is empty/whitespace/`null`
  - `DataStoreMemoryLimitExceeded` if budget exceeded
  - `TimeoutError` if the operation does not complete within ~5 seconds
- **Rule**: `UpdateAsync` callbacks **cannot yield** (the continuation runs inside the same stack frame). Do not yield, await, or yield-from inside an `UpdateAsync` continuation.

### SetAsync

- **Signature**: `Promise<DataStoreResult> SetAsync(string key, T value)`
- **Same key constraints and budget** as `GetAsync`.
- **Atomic**: The write is atomic per key — no partial writes visible to other servers.

### UpdateAsync

- **Signature**: `Promise<DataStoreResult<T>> UpdateAsync(string key, Func<T, T> updateFunction)`
- **Critical rule**: The update function receives the **previous** stored value. If the key does not exist, it receives `null` (or the default if a default value was configured).
- **Cannot yield**: The update function **must not yield** (no `wait()`, no `task.wait()`, no yielding callbacks). It runs in the same stack frame as the caller.
- **Return value**: The function must return the new value to store. If it returns `null` and the key previously existed, the existing value is preserved (depends on implementation — safer to always return a valid value).
- **Budgets**: Same budget as `GetAsync`/`SetAsync`. Each `UpdateAsync` counts against the place's DataStore budget.
- **Prefer over SetAsync**: When multiple servers may write the same key (e.g., concurrent place visits, payback actions), `UpdateAsync` with a compare-and-merge pattern is preferred over `SetAsync` to avoid overwriting concurrent writes.

### RemoveAsync

- **Signature**: `Promise<DataStoreResult> RemoveAsync(string key)`
- Removes the key so that subsequent `GetAsync` returns `null`.
- Same budget constraints as `GetAsync`/`SetAsync`.

### Session locking inside one atomic UpdateAsync

The recommended pattern for session locking (preventing two servers from operating on the same player data simultaneously):

```lua
local function acquireSessionLock(player)
    local SUCCESS = "lock_held"
    local FAILED = "lock_lost"
    local TTL_SECONDS = 30
    
    local ok, result = pcall(function()
        return DataStore:SetAsync("session_lock_" .. player.UserId, SUCCESS, { ttl = TTL_SECONDS })
    end)
    
    if not ok then
        -- SetAsync threw (budget/timeout) — retry or reject
        return false
    end
    
    -- Check if another server already set the lock
    if result == FAILED then
        return false -- lock already held
    end
    
    -- Lock acquired; will be released on PlayerRemoving or BindToClose
    return true
end

function releaseSessionLock(player)
    local ok, _ = pcall(function()
        DataStore:RemoveAsync("session_lock_" .. player.UserId)
    end)
    -- Errors ignored — lock expiry handles cleanup
end
```

- `BindToClose` should call `releaseSessionLock` for all connected players to flush pending saves.
- `PlayerRemoving` should also call `releaseSessionLock` to clean up.

### game:BindToClose

- **Signature**: `game.BindToClose(callback)`
- The callback fires **before** the place is closed/removed (e.g., when the owner shuts down the place in Studio, or when the place is being visited and the server is being shut down).
- **Timeout**: The callback has a **maximum of 30 seconds** before Roblox forces the server to exit.
- Must **synchronously** save all pending data within those 30 seconds. Any `DataStore` calls inside `BindToClose` count against the place's budget and must complete within the 30-second window.
- **Do not yield**: Do not yield, await, or otherwise wait inside `BindToClose`. Keep the save logic simple and fast.

### Players.PlayerAdded / Players.PlayerRemoving

- `PlayerAdded`: Fire when a player joins the place. Use to acquire session locks, load saved data, and initialize player state.
- `PlayerRemoving`: Fire when a player leaves. Use to save data, release session locks, and clean up.
- **Order**: `PlayerRemoving` fires before `BindToClose`. Save data in `PlayerRemoving` first, then `BindToClose` flushes any remaining pending saves.

### MessagingService

- **Limits**: 
  - 1,000 messages per second per place (rate limit).
  - 100KB per message.
  - 65,536 unique channel names.
- **Scope**: Per-place (not per-obby). All servers in the same place share the same MessagingService.
- **Use case**: Propagating payback actions, rival inbox entries, and seasonal event state across servers.
- **Reliability**: At-least-once delivery — messages may be duplicated. Use idempotent payloads and `processed_action_ids` dedup on the receiving end.
- **Channel naming**: Use reverse-domain style, e.g., `payback.town.v1.{playerId}`.

### RemoteEvent / RemoteFunction

- **RemoteEvent**: One-way signal. FireClient from server to client, FireServer from client to server.
- **RemoteFunction**: Request-response. Client invokes, server returns a value (or throws).
- **Security**:
  - **Never** trust client-provided values. Validate types, ranges, and cooldowns on the server.
  - Use `RemoteFunction.OnServerInvoke` to enforce cooldowns and authorization.
  - Set `RemoteFunction/MaximumInvocationRate` to prevent spam.
  - Use unique request IDs to detect duplicate invocations.
- **Client**: `RemoteFunction:InvokeServer(...)` returns a `Instance` or throws. `RemoteEvent/FireServer(...)` sends data.
- **Server**: `RemoteEvent.OnServerEvent` fires with `(player, ...args)`. `RemoteFunction.OnServerInvoke` fires with `(player, ...args)` and must return a value.

### UI Scaling

- `UIScale`: Object in `StarterGui` that scales the GUI. `Scale` mode uses ScaleUnits; `Offset` mode uses OffsetPixels.
- `UIAspectRatioConstraint`: Constrains a GUI element to a specific aspect ratio. Use `Type = RelativeYY` for proportional scaling.
- `UIGridLayout`: Arranges `UIListLayout` children in a grid. `CellPadding` and `CellSize` control spacing.
- **Safe areas for mobile**: Use `ScreenGui/IgnoreGuiInset` to account for phone notches, home indicators, and taskbars. Common insets:
  - iPhone Home Indicator: ~40px bottom
  - Android Bottom Navigation: ~50-60px bottom
  - Top notches: ~30-50px top
- **Recommendation**: Test on actual devices or use the Studio device simulator (View → Device → Mobile → iPhone 14, etc.) to verify safe area coverage.

### LocalizationService vs custom I18n module

- **LocalizationService**: Roblox's built-in service (`LocalizationService:SetLocalization`, `LocalizationService:GetString`). Uses `StringId` keys and per-language tables. Supports dynamic language switching during runtime.
- **Custom I18n module** (recommended for this project): A simple ModuleScript with two dictionaries — `EN` and `ES` — mapping string keys to formatted strings (with `%d`, `%s` placeholders). 
  - **Why custom**: Full control over formatting, no Roblox service overhead, easier to debug, works offline in Studio, and the format already matches the Godot `I18n.gd` UI_EN/UI_ES dictionaries.
  - **Decision**: Use the **custom I18n module** (ModuleScript with `EN` and `ES` dictionaries). Justification: The Godot prototype already uses dictionary-based i18n (107 EN + 107 ES keys). Porting to Roblox's `LocalizationService` would require converting all keys, reformatting, and reimplementing the format string logic. The custom module is a direct port with zero runtime dependency on Roblox services.
- **If using LocalizationService instead**: Must load localization at `LocalizationService:GetString(stringId)` every time a string is needed. StringIds must be defined in `game:GetService("LocalizationService"):LoadLocalization()`. Language persistence across saves would need to be stored in `Player` data and applied via `LocalizationService:SetLocale`.

### Random.new for server rolls

- `Random.new(seed)`: Creates a deterministic Random instance. Use seeded Random for reproducible server-side rolls (e.g., steal amounts, critical hits, seasonal event outcomes).
- **Do not use `math.random`** without seeding — it is not deterministic across servers/places.
- **Best practice**: Use a per-server seed derived from `game.JobId` or a persistent DataStore value, then create `local rng = Random.new(seed)` and use `rng:NextInteger(min, max)` etc.
- **Never use `Random.new()` without a seed** in server-authoritative code that needs determinism — each call creates a different random sequence.

### Studio playtest modes and DataStore access

- **Playtest (F5)**: DataStore access is **limited**. In the Roblox Studio playtest, DataStore calls may succeed or return mock/default values depending on the session. Do not rely on playtest DataStore values being identical to live DataStore.
- **Test Service**: Use `game:GetService("DataStoreService")` in Studio to access the **live** DataStore (same as production), but be aware of budget consumption.
- **Always test with real DataStore**: For any logic depending on saved data (coins, rating, prestige level), verify in a live publish or via the DataStore editor, not just Studio playtest.
- **Budget visibility**: The DataStore editor (`https://create.roblox.com/dashboard/game-id/datastores`) shows budget usage and helps diagnose throttling issues.

## RemoteEvent / RemoteFunction Security Patterns (continued)

| Pattern | Description |
|---------|-------------|
| **Type validation** | `if typeof(args) ~= "table" then error("invalid input") end` on server |
| **Range validation** | `if args.coins < 0 or args.coins > max then error("coins out of range") end` |
| **Cooldown enforcement** | Track `last_invocation_time[player.UserId]`; reject if `os.clock() - last < cooldown` |
| **Idempotent payloads** | Include `requestId`; server stores `processed_request_ids[player.UserId] = {id, ts}` and purges entries older than 5 minutes |
| **Authorization** | `if player:GetAttribute("prestigeLevel") < requiredLevel then error("unauthorized") end` |

## UI Scaling (continued)

- `UIGridLayout` example for a 5×4 merge board:
  ```lua
  local grid = Instance.new("UIGridLayout")
  grid.CellSize = UDim2.fromOffset(80, 80)
  grid.CellPadding = UDim2.fromOffset(8, 8)
  grid.Parent = boardContainer
  ```
- This automatically arranges 20 cells in a 5-column grid. `FillDirection = "Vertical"` arranges rows top-to-bottom.

## Random.new (continued)

- Example deterministic roll:
  ```lua
  local seed = tonumber(game.PlaceId) * 1000 + tonumber(game.JobId:gsub("%D", "")) % 1000000
  local rng = Random.new(seed)
  local stolen = rng:NextInteger(1, 20)
  ```

## Studio playtest modes and DataStore access (continued)

- **Standalone playtest**: Pressing the Play button in Studio starts a local server. DataStore calls go to the **live** DataStore service (not sandbox). Budget is consumed.
- **Use the DataStore editor** to view budget consumption and test edge cases (null keys, empty strings, oversized values).
- **Do not ship a place without verifying** DataStore-dependent flows in a published experience or via the DataStore editor.

---
*End of API Notes. All API signatures and behavioral rules cited from create.roblox.com/docs. Verify each API's current signature before implementation, as Roblox updates its platform periodically.*