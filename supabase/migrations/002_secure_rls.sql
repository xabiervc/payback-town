-- Payback Town M2 — Secure RLS and RPC functions.
-- Run this once in the Supabase SQL Editor (Project: drixbikyahsagpdxbzio).
-- This migration REPLACES the permissive policies from supabase/schema.sql
-- with auth.uid()-scoped policies and SECURITY DEFINER RPCs.
--
-- IMPORTANT: Run supabase/schema.sql FIRST, then this file.

----------------------------------------------------------------------
-- 1. Drop the old, overly-permissive policies by their real names
----------------------------------------------------------------------

drop policy if exists "Public profiles are readable" on public.profiles;
drop policy if exists "Players can create profiles" on public.profiles;
drop policy if exists "Players can update profiles" on public.profiles;
drop policy if exists "Players can create paybacks" on public.paybacks;
drop policy if exists "Players can read payback history" on public.paybacks;

----------------------------------------------------------------------
-- 2. Profiles: private per-user access only
----------------------------------------------------------------------

-- Players can read their own profile and opponents' public fields only via RPC.
create policy "Profiles: owners can read own row"
  on public.profiles for select
  using (auth.uid() = id);

-- Players can insert their own profile row (anonymous sign-up).
create policy "Profiles: owners can insert own row"
  on public.profiles for insert
  with check (auth.uid() = id);

-- Players can update their own profile row.
create policy "Profiles: owners can update own row"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

----------------------------------------------------------------------
-- 3. Paybacks: no direct client inserts, defenders read received rows
----------------------------------------------------------------------

-- No direct client inserts: paybacks are written only by perform_payback RPC.
-- (No insert/select/update/delete policies granted to anon/authenticated here.)

-- Defenders can read paybacks received against their own profile.
create policy "Paybacks: defenders read own received rows"
  on public.paybacks for select
  using (defender_id = auth.uid());

-- Attackers can read paybacks they sent (own rows only).
create policy "Paybacks: attackers read own sent rows"
  on public.paybacks for select
  using (attacker_id = auth.uid());

----------------------------------------------------------------------
-- 4. RPC: find_rivals — SECURITY DEFINER, returns public rival data only
----------------------------------------------------------------------

create or replace function public.find_rivals(
  target_rating integer,
  max_count integer default 5
)
returns table (
  id uuid,
  village_name text,
  village_rating integer
)
language sql
security definer
set search_path = public
as $$
  select id, village_name, village_rating
  from public.profiles
  where id <> auth.uid()
    and village_rating between target_rating - 15 and target_rating + 15
  order by abs(village_rating - target_rating)
  limit max_count;
$$;

----------------------------------------------------------------------
-- 5. RPC: perform_payback — SECURITY DEFINER, server-computed amount
----------------------------------------------------------------------

create or replace function public.perform_payback(
  p_defender_id uuid,
  p_amount integer default null
)
returns table (
  id bigint,
  attacker_id uuid,
  defender_id uuid,
  amount integer,
  payback_day date,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_attacker_id uuid := auth.uid();
  v_amount integer;
  v_payback_day date := current_date;
  v_existing_count integer;
begin
  -- Reject self-attack
  if v_attacker_id = p_defender_id then
    raise exception 'Self-attack is not allowed';
  end if;

  -- Reject duplicates: unique (attacker_id, payback_day)
  select count(*) into v_existing_count
  from public.paybacks
  where attacker_id = v_attacker_id
    and payback_day = v_payback_day;

  if v_existing_count > 0 then
    raise exception 'Already performed a payback today';
  end if;

  -- Amount: server-computed, clamped to 1..20.
  -- If the client supplies an amount, validate it; otherwise compute a default.
  if p_amount is not null then
    if p_amount < 1 or p_amount > 20 then
      raise exception 'Amount must be between 1 and 20';
    end if;
    v_amount := p_amount;
  else
    -- Default: small random amount within the cap
    v_amount := 1 + (floor(random() * 20))::integer;
  end if;

  insert into public.paybacks (attacker_id, defender_id, amount, payback_day)
  values (v_attacker_id, p_defender_id, v_amount, v_payback_day)
  returning id, attacker_id, defender_id, amount, payback_day, created_at;
end;
$$;

----------------------------------------------------------------------
-- 6. Grant execute on RPCs to authenticated and anonymous users
----------------------------------------------------------------------

grant execute on function public.find_rivals(integer, integer) to anon, authenticated;
grant execute on function public.perform_payback(uuid, integer) to anon, authenticated;

----------------------------------------------------------------------
-- 7. Indexes (idempotent)
----------------------------------------------------------------------

create index if not exists profiles_rating_idx on public.profiles (village_rating);
create index if not exists paybacks_defender_idx on public.paybacks (defender_id, created_at desc);
create index if not exists paybacks_attacker_idx on public.paybacks (attacker_id, created_at desc);
create unique index if not exists paybacks_attacker_day_idx on public.paybacks (attacker_id, payback_day);

----------------------------------------------------------------------
-- Notes
----------------------------------------------------------------------
-- The unique index paybacks_attacker_day_idx enforces one payback per attacker per day
-- at the database level, providing defense in depth alongside the RPC check.
