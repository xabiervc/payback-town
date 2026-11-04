# M2 Supabase setup

The backend wiring targets project `drixbikyahsagpdxbzio`.

1. Open the Supabase SQL Editor for the project.
2. Run `supabase/schema.sql`.
3. The project's public publishable key is already configured in `scripts/autoload/SupabaseConfig.gd`.
4. Run the Godot project. If the backend is unavailable, the game falls back to local offline data.

The current client exposes profile upsert, rating-based rival lookup, and payback creation. The SQL schema also adds a server-side unique attacker/day constraint, so a client cannot create two paybacks for the same day. Player authentication remains the next hardening step before public testing.

The REST endpoints for both `profiles` and `paybacks` have been verified successfully and currently return empty tables, as expected for a new project.
