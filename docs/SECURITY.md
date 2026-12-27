# Payback Town — Security Model

**Status:** Phase 0 / M2 design. Review before enabling the online social layer.

## Threat model

The game is a client-authored Godot mobile app connecting to Supabase over HTTPS.
The client is considered **untrusted**: a modified client can send arbitrary
HTTP requests, lie about the player's village rating, score, or stolen amount,
and replay or fabricate actions within the limits the server enforces.

The server (Supabase Postgres + RLS + RPC) is the trust boundary. All security
decisions are made server-side; the client only requests actions and displays
results.

## Supabase schema (supabase/schema.sql)

Tables: `public.profiles`, `public.paybacks`. Row Level Security is enabled on
both.

### Current (pre-migration) policies — too permissive

| Policy | Table | Operation | Rule | Problem |
|--------|-------|-----------|------|---------|
| Public profiles are readable | profiles | select | `true` | Anyone can read any profile |
| Players can create profiles | profiles | insert | `true` | Anyone can create any profile row |
| Players can update profiles | profiles | update | `true` | Anyone can update any profile row |
| Players can create paybacks | paybacks | insert | `true` | Clients can inject forged paybacks |
| Players can read payback history | paybacks | select | `true` | Anyone can read all payback rows |

These policies mean `auth.uid()` is effectively ignored: a modified client can
read rivals' full profiles, forge paybacks, and inflate ratings.

## Migration: supabase/migrations/002_secure_rls.sql

Run this in the Supabase SQL Editor **after** `supabase/schema.sql`. It:

1. **Drops** all five permissive policies by name.
2. **Profiles:** select/insert/update only where `auth.uid() = id`. No public
   profile listing — rival discovery goes through `find_rivals()` RPC instead.
3. **Paybacks:** no direct client insert/select/update/delete policies.
   Defenders read received rows (`defender_id = auth.uid()`); attackers read
   their own sent rows (`attacker_id = auth.uid()`).
4. **RPC `find_rivals(target_rating, count)`** (`security definer`): returns only
   `id, village_name, village_rating` for non-self profiles within ±15 rating.
   Clients cannot read full profiles or arbitrary rows.
5. **RPC `perform_payback(defender_id, amount?)`** (`security definer`):
   - Rejects self-attack (`attacker_id = defender_id`).
   - Rejects duplicates via `unique (attacker_id, payback_day)` index and
     explicit count check.
   - Server sets `payback_day = current_date`.
   - Amount clamped to 1–20; client-supplied amounts are validated, not trusted.
6. Grants `execute` on both RPCs to `anon` and `authenticated`.

**PENDING – OWNER MUST RUN:** This migration has not been applied to the live
Supabase project. The project owner must run it in the SQL Editor before the
online social layer is considered secure.

## Anonymous Supabase Auth (client-side, planned)

`scripts/autoload/SupabaseClient.gd` currently sends `apikey` and
`Authorization: Bearer <ANON_KEY>` on every request — this is the Supabase
anon key, not a user JWT, so `auth.uid()` is null and RLS rows are inaccessible.

Planned hardening (0.4b):
- Anonymous sign-in via Supabase Auth (`signInWithAnonymous`).
- Store access + refresh tokens; refresh before expiry.
- Send `Authorization: Bearer <user_jwt>` on every request so `auth.uid()`
  resolves to the actual player.
- Fall back to offline/local data when the backend is unavailable.

## What remains forgeable (even after migration)

A modified client can:

1. **Lie about village rating** — the profile row can only be updated by its
   owner (`auth.uid() = id`), so a player can set any rating they want. This
   affects matchmaking in `find_rivals()` and the computed steal amount.
2. **Fabricate payback amounts** — `perform_payback()` accepts an optional
   `amount` parameter validated to 1–20. A client can request the maximum 20
   every time, but cannot exceed the cap.
3. **Inflate Feud Season ranking** — since rating and payback counts are
   client-influenced, a determined player can reach the top of a season
   leaderboard without playing legitimately.

### Mitigations

- Steal amount is **capped at 1–20 for everyone** with no pay-to-win bypass
  (R12). The cap limits the impact of rating inflation.
- `perform_payback()` enforces **one payback per attacker per day** at the DB
  level (unique index on `attacker_id, payback_day`).
- Self-attacks are rejected server-side.
- Rival matchmaking is bounded (±15 rating) so a player cannot match against
  arbitrarily weak or strong targets.

## Client-side secrets

`scripts/autoload/SupabaseConfig.gd` contains the Supabase project URL and the
published **anon key**. This is intended to be public (it is embedded in the
client). No service-role key or secret is stored in the repository.

## Android

No hardcoded API keys in the APK/AAB beyond the Supabase anon key (which is
public by design). Keystore and signing passwords are kept in `export_credentials.cfg`
(gitignored, never committed).

## Audit checklist

- [ ] `supabase/migrations/002_secure_rls.sql` run in Supabase SQL Editor
- [ ] Anonymous auth implemented in SupabaseClient.gd with JWT on every request
- [ ] RLS policies verified: profiles private, paybacks defender/attacker-scoped
- [ ] RPC `find_rivals` and `perform_payback` tested as SECURITY DEFINER
- [ ] `auth.uid()` resolves correctly for anonymous users
- [ ] No secret keys committed to the repository (grep confirmed)
