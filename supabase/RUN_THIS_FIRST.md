# Payback Town — Supabase Migrations (Owner Action Required)

This document contains step-by-step instructions for running the Supabase SQL migrations in the Supabase SQL Editor. **You must run these manually** — there is no CLI tool available in this session.

## Prerequisites

- Supabase project: `drixbikyahsagpdxbzio`
- Access to Supabase SQL Editor at: https://app.supabase.com/project/drixbikyahsagpdxbzio/sql
- Migration 001 (`supabase/schema.sql`) must be applied FIRST

## Migration Order

Run these in order in the Supabase SQL Editor:

| Step | File | Description |
|------|------|-------------|
| 1 | `supabase/schema.sql` | Create profiles and paybacks tables with permissive RLS |
| 2 | `supabase/migrations/002_secure_rls.sql` | Replace permissive policies with auth.uid()-scoped policies + SECURITY DEFINER RPCs |
| 3 | `supabase/migrations/003_feud_season.sql` | Feud Season tables, scoring RPCs |
| 4 | `supabase/migrations/004_anti_abuse.sql` | Anti-abuse rate limits, anomaly log |

## Step-by-Step Instructions

### Step 1: Apply supabase/schema.sql

1. Open the Supabase SQL Editor for project `drixbikyahsagpdxbzio`
2. Copy the entire contents of `supabase/schema.sql`
3. Paste into the SQL Editor
4. Click **Run**

### Step 2: Apply supabase/migrations/002_secure_rls.sql

1. Open the Supabase SQL Editor
2. Copy the entire contents of `supabase/migrations/002_secure_rls.sql`
3. Paste into the SQL Editor
4. Click **Run**

This migration:
- Drops 5 permissive policies from `profiles` and `paybacks`
- Creates `auth.uid()`-scoped policies for profiles (owners read/insert/update own row)
- Creates `auth.uid()`-scoped policies for paybacks (defenders/attackers read own rows)
- Creates `find_rivals()` SECURITY DEFINER RPC — returns public rival data only
- Creates `perform_payback()` SECURITY DEFINER RPC — server-computed amount clamped to 1–20
- Grants execute on RPCs to anon and authenticated
- Creates unique index `paybacks_attacker_day_idx` (one payback per attacker per day)

### Step 3: Apply supabase/migrations/003_feud_season.sql

1. Open the Supabase SQL Editor
2. Copy the entire contents of `supabase/migrations/003_feud_season.sql`
3. Paste into the SQL Editor
4. Click **Run**

This migration:
- Creates `seasons` table with weekly season tracking
- Creates `season_scores` table with unique (season_id, player_id)
- Creates `season_rank()` RPC — returns leaderboard for a season
- Creates `record_season_score()` RPC — accumulates player score (additive, own score only)
- Grants execute on RPCs

### Step 4: Apply supabase/migrations/004_anti_abuse.sql

1. Open the Supabase SQL Editor
2. Copy the entire contents of `supabase/migrations/004_anti_abuse.sql`
3. Paste into the SQL Editor
4. Click **Run**

This migration:
- Creates `rate_limits` table for per-action-type rate limiting
- Creates `anomaly_log` table for suspicious activity detection
- Creates `check_rate_limit()` RPC — enforces per-hour limits
- Creates `log_anomaly()` RPC — logs suspicious client events

## Verification Queries

After applying all migrations, run these queries in the SQL Editor to verify:

```sql
-- Check that restrictive policies exist (no permissive ones)
select polname from pg_policy where polrelid = 'public.profiles'::regclass;
select polname from pg_policy where polrelid = 'public.paybacks'::regclass;

-- Check that SECURITY DEFINER RPCs exist
select proname from pg_proc where proname in ('find_rivals', 'perform_payback', 'season_rank', 'record_season_score');

-- Check that perform_payback enforces amount cap (should fail for amount > 20)
-- This requires executing via the RPC with a test amount

-- Check unique index for one payback per attacker per day
select indexname from pg_indexes where indexname = 'paybacks_attacker_day_idx';
```

## Rollback Script

If you need to roll back migration 002, run this in the SQL Editor:

```sql
-- Rollback 002 — restore permissive policies
drop policy if exists "Profiles: owners can read own row" on public.profiles;
drop policy if exists "Profiles: owners can insert own row" on public.profiles;
drop policy if exists "Profiles: owners can update own row" on public.profiles;
drop policy if exists "Paybacks: defenders read own received rows" on public.paybacks;
drop policy if exists "Paybacks: attackers read own sent rows" on public.paybacks;
drop function if exists public.find_rivals(integer, integer);
drop function if exists public.perform_payback(uuid, integer);
create policy "Public profiles are readable" on public.profiles for select using (true);
create policy "Players can create profiles" on public.profiles for insert with check (true);
create policy "Players can update profiles" on public.profiles for update using (true) with check (true);
create policy "Players can create paybacks" on public.paybacks for insert with check (true);
create policy "Players can read payback history" on public.paybacks for select using (true);
```

## Client-Side Safety Before Migration

The `SupabaseClient.gd` code is safe **before** the migration is applied:
- If `find_rivals`/`perform_payback` return "function not found" (404/PGRST202), the client falls back to local rivals without errors or stuck UI
- All RPC calls check `_ensure_authenticated()` first
- 401 handling triggers refresh-token flow then re-sign-in
- Request-type tracking routes responses reliably

SupabaseClient is marked **WRITTEN-NOT-VERIFIED** until migration 002 is applied and end-to-end test with two anonymous profiles runs successfully.