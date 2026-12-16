-- Run once in the Supabase SQL editor. Each user can only see and write their own results. One row per quiz attempt.
create table public.quiz_results (
  id         bigint generated always as identity primary key,
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  module     int  not null check (module between 0 and 10),
  audience   text not null check (audience in ('t','a1','a2')),
  score      int  not null check (score >= 0),
  total      int  not null check (total > 0),
  updated_at timestamptz not null default now()
);
create index quiz_results_user_idx on public.quiz_results (user_id, updated_at);
alter table public.quiz_results enable row level security;
create policy "read own"   on public.quiz_results for select using (auth.uid() = user_id);
create policy "insert own" on public.quiz_results for insert with check (auth.uid() = user_id);
create policy "update own" on public.quiz_results for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "delete own" on public.quiz_results for delete using (auth.uid() = user_id);

-- Account deletion (also in supabase-update.sql for existing projects)
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = '' as $$
begin
  delete from auth.users where id = auth.uid();
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- Video progress: furthest point reached per user and video (key "module.audience", e.g. "4.2").
create table if not exists public.video_progress (
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  video      text not null check (video ~ '^[0-9]{1,2}\.[1-3]$'),
  seconds    real not null check (seconds >= 0),
  duration   real not null check (duration > 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, video)
);
alter table public.video_progress enable row level security;
create policy "read own vp"   on public.video_progress for select using (auth.uid() = user_id);
create policy "insert own vp" on public.video_progress for insert with check (auth.uid() = user_id);
create policy "update own vp" on public.video_progress for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
