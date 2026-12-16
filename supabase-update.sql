-- Run once in the Supabase SQL editor (after supabase.sql). Adds the final quiz (module 10) and "delete my account".
alter table public.quiz_results drop constraint quiz_results_module_check;
alter table public.quiz_results add constraint quiz_results_module_check check (module between 0 and 10);

create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = '' as $$
begin
  delete from auth.users where id = auth.uid();
end;
$$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- Keep every quiz attempt (with its date) instead of only the last one per module/audience.
alter table public.quiz_results drop constraint quiz_results_pkey;
alter table public.quiz_results add column id bigint generated always as identity primary key;
create index if not exists quiz_results_user_idx on public.quiz_results (user_id, updated_at);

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
