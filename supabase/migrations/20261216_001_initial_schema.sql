-- Tsigo initial PostgreSQL schema for Supabase.
-- Run via Supabase CLI (`supabase db push`) or directly in the SQL Editor.

create table if not exists public.habits (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(trim(name)) > 0),
  description text not null default '',
  icon_key text not null,
  color_value bigint not null,
  frequency_type text not null
    check (frequency_type in ('daily', 'specific_days', 'weekly_goal')),
  frequency_weekdays smallint[],
  frequency_times_per_week smallint,
  created_at date not null,
  is_archived boolean not null default false,
  sort_order integer not null default 0,
  updated_at timestamptz not null default now(),

  -- Database-level domain invariant matching Dart's sealed HabitFrequency.
  constraint habits_frequency_payload_check check (
    (
      frequency_type = 'daily'
      and frequency_weekdays is null
      and frequency_times_per_week is null
    )
    or (
      frequency_type = 'specific_days'
      and frequency_weekdays is not null
      and array_length(frequency_weekdays, 1) between 1 and 7
      and frequency_weekdays <@ array[1, 2, 3, 4, 5, 6, 7]::smallint[]
      and frequency_times_per_week is null
    )
    or (
      frequency_type = 'weekly_goal'
      and frequency_weekdays is null
      and frequency_times_per_week between 1 and 7
    )
  )
);

create table if not exists public.habit_completions (
  habit_id uuid not null references public.habits(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  date date not null,
  completed_at timestamptz not null default now(),
  -- Composite primary key guarantees binary (at most once per day) tracking.
  primary key (habit_id, date)
);

create index if not exists idx_habits_user_sort
  on public.habits (user_id, sort_order, created_at);

create index if not exists idx_habit_completions_user_habit
  on public.habit_completions (user_id, habit_id, date desc);

-- Keep updated_at current on every update to public.habits.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_habits_set_updated_at on public.habits;
create trigger trg_habits_set_updated_at
  before update on public.habits
  for each row
  execute function public.set_updated_at();

-- Row Level Security (RLS): each authenticated user can only access their own rows.
alter table public.habits enable row level security;
alter table public.habit_completions enable row level security;

create policy "Users can view their own habits"
  on public.habits for select
  using (auth.uid() = user_id);

create policy "Users can insert their own habits"
  on public.habits for insert
  with check (auth.uid() = user_id);

create policy "Users can update their own habits"
  on public.habits for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Users can delete their own habits"
  on public.habits for delete
  using (auth.uid() = user_id);

create policy "Users can view their own completions"
  on public.habit_completions for select
  using (auth.uid() = user_id);

create policy "Users can insert completions for their own habits"
  on public.habit_completions for insert
  with check (
    auth.uid() = user_id
    and exists (
      select 1
      from public.habits h
      where h.id = habit_id and h.user_id = auth.uid()
    )
  );

create policy "Users can delete their own completions"
  on public.habit_completions for delete
  using (auth.uid() = user_id);

-- Enable Supabase Realtime so changes sync live between iPhone (PWA) and PC.
-- REPLICA IDENTITY FULL ensures filtered DELETE events include `user_id`.
alter table public.habits replica identity full;
alter table public.habit_completions replica identity full;
alter publication supabase_realtime add table public.habits;
alter publication supabase_realtime add table public.habit_completions;
