# Mobile build notes

The project is configured for a portrait mobile viewport and uses Godot's mobile renderer.

## Current demo validation

- Godot 4.7.2 headless project load: passed.
- First-session flow test: passed (`spawn -> merge -> reward -> decoration -> sync`).
- Supabase REST tables: verified with HTTP 200 for `profiles` and `paybacks`.

## Android export

An Android export preset is included in `export_presets.cfg` with the package name `com.paybacktown.game`, ARM64 architecture, portrait orientation and immersive mode. The local machine currently has no Android SDK build-tools or Godot export templates installed, so producing the APK still requires installing those dependencies. The project itself is marked as `Mobile` and uses portrait orientation.
