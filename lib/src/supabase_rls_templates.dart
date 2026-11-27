class SupabaseRlsTemplates {
  /// Ready-to-run SQL for Supabase SQL Editor:
  /// 1. `user_sync_records` with strict per-user RLS (`auth.uid() = user_id`)
  /// 2. `leaderboard_scores` with public read + authenticated own-row upsert
  /// 3. `delete_own_account()` SECURITY DEFINER RPC for Play Store compliance
  static String generateStarterSql({
    String syncTable = 'user_sync_records',
    String leaderboardTable = 'leaderboard_scores',
  }) {
    return '''
-- 1. Offline-first multi-collection sync table with strict Row-Level Security
create table if not exists public.$syncTable (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  collection text not null,
  record_id text not null,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  hlc_counter integer not null default 0,
  deleted boolean not null default false,
  primary key (user_id, collection, record_id)
);

alter table public.$syncTable enable row level security;

create policy "Users manage only their own synced records"
  on public.$syncTable
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 2. Optional public leaderboard table
create table if not exists public.$leaderboardTable (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  display_name text not null,
  score integer not null default 0,
  updated_at timestamptz not null default now()
);

alter table public.$leaderboardTable enable row level security;

create policy "Anyone can view leaderboard"
  on public.$leaderboardTable for select using (true);

create policy "Authenticated users upsert own score"
  on public.$leaderboardTable for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 3. Play Store mandatory self-service account deletion RPC (no service_role key in app!)
create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
set search_path = public
as \$\$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  delete from auth.users where id = auth.uid();
end;
\$\$;

grant execute on function public.delete_own_account() to authenticated;
''';
  }
}
