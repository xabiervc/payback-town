# Require Strategy — Payback Town Roblox port

This document defines the session-scoped `require()` strategy used by Lune test suites and pure Luau modules in the Payback Town Roblox port.

## Constraint

Lune requires all `require()` paths to start with `./`, `../`, or `@`. Bare module names (e.g. `require("Grid")`) are rejected. Every `require()` path is resolved relative to the directory of the file containing the call.

## Convention

All `require()` paths follow one pattern: traverse up from the file's directory to the `roblox/` project root, then traverse down to the target module. No absolute paths, no module-name-only requires.

```
<caller directory>  ../  ...  <target relative to roblox/>
```

## Layers

### 1. Test runner: `tests/run_all.luau`

Requires each test suite from `tests/suites/`:

```lua
local GridSuite = require("../tests/suites/Grid")
```

From `tests/run_all.luau`, `../` goes up to `roblox/`, then `tests/suites/Grid` descends to `roblox/tests/suites/Grid.luau`.

### 2. Test suites: `tests/suites/<Name>.luau`

Require production modules from `ReplicatedStorage/` or `ServerScriptService/`:

```lua
-- Pure logic module
local ToastQueue = require("../../ReplicatedStorage/Payback/GameLogic/ToastQueue")

-- Server module
local GameServer = require("../../ServerScriptService/Payback/GameServer/GameServer")

-- Config module
local EconomyConfig = require("../../ReplicatedStorage/Payback/Config/EconomyConfig")

-- Test support module (same tests/ tree)
local MockStore = require("../support/MockStore")
```

From `tests/suites/<Name>.luau`, `../../` goes up to `roblox/`, then `ReplicatedStorage/...` or `ServerScriptService/...` descends to the target.

### 3. Production modules: `ReplicatedStorage/Payback/GameLogic/<Module>.luau`

Require sibling modules within the same directory:

```lua
local Steal = require("./Steal")
```

`./` resolves relative to the module's own directory.

## Rule Summary

| Caller | Target | Pattern | Example |
|--------|--------|---------|---------|
| `tests/run_all.luau` | Test suite | `../tests/suites/<Name>` | `require("../tests/suites/Grid")` |
| `tests/suites/<Name>.luau` | Production module | `../../ReplicatedStorage/...` | `require("../../ReplicatedStorage/Payback/GameLogic/ToastQueue")` |
| `tests/suites/<Name>.luau` | Server module | `../../ServerScriptService/...` | `require("../../ServerScriptService/Payback/GameServer/GameServer")` |
| `tests/suites/<Name>.luau` | Test support | `../support/<Name>` | `require("../support/MockStore")` |
| `ReplicatedStorage/.../<Module>.luau` | Sibling module | `./<Name>` | `require("./Steal")` |

## Rationale

- **Session-scoped**: Each test file is an isolated session; `require()` paths are relative to that file, not to a global module path.
- **No package.path manipulation**: Lune resolves `require()` natively; no `package.path` hacks.
- **Explicit and auditable**: Every dependency is visible at the call site; the depth of `../` always leads back to `roblox/`.
- **Lune-compatible**: All paths start with `./` or `../`, satisfying Lune's require path validation.

## Adding a new test suite

1. Create `tests/suites/<Name>.luau` returning a function.
2. Require production modules with `../../ReplicatedStorage/Payback/GameLogic/<Module>` or `../../ServerScriptService/Payback/<Module>`.
3. Add `local <Name>Suite = require("../tests/suites/<Name>")` and `runSuite("<Name>", <Name>Suite)` to `tests/run_all.luau`.
4. Run `stylua --check .` and `lune run tests/run_all.luau` to verify.