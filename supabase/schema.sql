-- Cloud sync setup for the StrongLifts 5x5 Tracker.
--
-- The tracker lives in its own `fitness` schema inside a Supabase project it
-- shares with other apps (currently the Jupiter project). It references only
-- auth.users -- never another app's tables -- so it can be moved again by
-- copying this schema and its one table.
--
-- Run this once in the SQL editor. Do NOT add it as a migration in the host
-- project's migration history: the host app's own repo owns that history, and
-- an unknown remote migration would break its `supabase db push`.
--
-- After running it, expose the schema to the API:
--   Dashboard > Project Settings > Data API > Exposed schemas > add `fitness`.
-- The app's Supabase client is created with { db: { schema: 'fitness' } }.
--
-- Each signed-in user's entire app state (history, exercises, weights, plate
-- inventory, etc.) is one JSON blob, and row-level security limits every user
-- to their own row.

create schema if not exists fitness;

create table if not exists fitness.user_state (
  user_id uuid primary key references auth.users (id) on delete cascade,
  state jsonb not null,
  updated_at timestamptz not null default now()
);

alter table fitness.user_state enable row level security;

drop policy if exists "Users can read their own state" on fitness.user_state;
create policy "Users can read their own state"
  on fitness.user_state for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert their own state" on fitness.user_state;
create policy "Users can insert their own state"
  on fitness.user_state for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update their own state" on fitness.user_state;
create policy "Users can update their own state"
  on fitness.user_state for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Only signed-in users touch the table; anonymous visitors get nothing.
grant usage on schema fitness to authenticated, service_role;
grant select, insert, update on fitness.user_state to authenticated;
grant all on fitness.user_state to service_role;
revoke all on fitness.user_state from anon;
