# Toolchain — Payback Town Roblox port

## Installed tools (verified)

| Tool | Version | Source | Purpose |
|------|---------|--------|---------|
| Rojo | 7.8.1 | WinGet package `Rojo.Rojo` | Build `.rbmx` place from Luau source via `default.project.json` |
| StyLua | 2.7.0 | WinGet package `JohnnyMorganz.StyLua` | Luau code formatter |
| Lune | Available via WinGet `Lune.Lune` | WinGet package `Lune.Lune` | Luau type checker / linter (runtime + testing) |

**Executable paths**:
- `C:\Users\Usuario\AppData\Local\Microsoft\WinGet\Packages\Rojo.Rojo_Microsoft.Winget.Source_8wekyb3d8bbwe\rojo.exe`
- `C:\Users\Usuario\AppData\Local\Microsoft\WinGet\Packages\JohnnyMorganz.StyLua_Microsoft.Winget.Source_8wekyb3d8bbwe\stylua`
- Lune: WinGet-installed, PATH-dependent (`c:\Users\Usuario\AppData\Local\Microsoft\WinGet\Packages\Lune.Lune_Microsoft.Winget.Source_8wekyb3d8bbwe\lune`)

## Not yet installed

| Tool | Status | Fallback |
|------|--------|----------|
| Selene | NOT INSTALLED | Lune's built-in linting; manual code review |
| Roblox Studio | Check at `C:\Users\Usuario\AppData\Local\Roblox\Versions\version-*/RobloxStudioBeta.exe` | R7 requires owner sign-in (OWNER-ACTION) |

## Toolchain decisions

- **Formatter**: StyLua (config: `.stylua.toml` in `roblox/`)
- **Type checker / linter**: Lune (config: `selene.toml` in `roblox/`, but Lune can replace Selene for most checks)
- **Build**: Rojo (`default.project.json` → `.rbmx` place)
- **Tests**: Lune for Luau unit tests in `roblox/tests/`
- **Entry script**: `roblox/tests/run_all.ps1` (PowerShell) + `roblox/tests/run_all.sh` fallback

## Installing missing tools

Selene can be installed via WinGet or via `cargo install selene` (requires Rust toolchain — not installed). If Selene cannot be installed, Lune's `lune check` provides type checking and `lune run` runs tests with `--lint` support.

## Build command

```powershell
# From roblox/ directory
./rojo.exe build default.project.json -o output/PaybackTown.rbmx
```

## Format command

```powershell
stylua --config-path .stylua.toml roblox/src/
```

## Check command (Lune)

```powershell
lune check
lune run roblox/tests/run_all.luau
```

---
*End of toolchain doc. Update versions when tools are upgraded.*