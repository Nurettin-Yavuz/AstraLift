-- Create profiles table
create table public.profiles (
  id uuid references auth.users on delete cascade primary key,
  email text not null,
  display_name text not null,
  boy float8 default 0.0,
  kilo float8 default 0.0,
  spor_gunu int4 default 3,
  current_rank text default 'Bronze 1',
  is_profile_completed bool default false,
  joined_at timestamptz default now(),
  antrenman_programi jsonb default '{}'::jsonb,
  login_provider text default 'email',
  is_email_verified bool default false,
  secili_hareketler jsonb default '[]'::jsonb,
  photo_url text,
  current_season text default '',
  current_season_volume float8 default 0.0,
  peak_rank text default 'Bronze 1',
  previous_season_rank text default '',
  streak_count int4 default 0,
  last_workout_date timestamptz,
  weekly_volume float8 default 0.0,
  weekly_sets_count int4 default 0,
  last_active_week text default '',
  pr_records jsonb default '{}'::jsonb
);

-- Enable RLS for profiles
alter table public.profiles enable row level security;

-- Create policies for profiles
create policy "Allow public read access to profiles"
  on public.profiles for select
  using (true);

create policy "Allow users to insert their own profile"
  on public.profiles for insert
  with check (auth.uid() = id);

create policy "Allow users to update their own profile"
  on public.profiles for update
  using (auth.uid() = id);

-- Create exercise_logs table
create table public.exercise_logs (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  hareket_adi text not null,
  tarih timestamptz default now() not null,
  setler jsonb default '[]'::jsonb not null
);

-- Enable RLS for exercise_logs
alter table public.exercise_logs enable row level security;

-- Create policies for exercise_logs
create policy "Allow users to read their own exercise logs"
  on public.exercise_logs for select
  using (auth.uid() = user_id);

create policy "Allow users to insert their own exercise logs"
  on public.exercise_logs for insert
  with check (auth.uid() = user_id);

create policy "Allow users to update their own exercise logs"
  on public.exercise_logs for update
  using (auth.uid() = user_id);

create policy "Allow users to delete their own exercise logs"
  on public.exercise_logs for delete
  using (auth.uid() = user_id);

-- Create kilo_history table
create table public.kilo_history (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  kilo float8 not null,
  tarih timestamptz default now() not null
);

-- Enable RLS for kilo_history
alter table public.kilo_history enable row level security;

-- Create policies for kilo_history
create policy "Allow users to read their own kilo history"
  on public.kilo_history for select
  using (auth.uid() = user_id);

create policy "Allow users to insert their own kilo history"
  on public.kilo_history for insert
  with check (auth.uid() = user_id);

-- Create feedback table
create table public.feedback (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  tip text not null,
  mesaj text not null,
  tarih timestamptz default now() not null,
  durum text default 'yapılmadı' not null
);

-- Enable RLS for feedback
alter table public.feedback enable row level security;

-- Create policies for feedback
create policy "Allow users to read their own feedback"
  on public.feedback for select
  using (auth.uid() = user_id);

create policy "Allow users to insert their own feedback"
  on public.feedback for insert
  with check (auth.uid() = user_id);

-- Create automatic profile trigger on signup
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, display_name, login_provider)
  values (
    new.id,
    new.email,
    coalesce(
      nullif(new.raw_user_meta_data->>'name', ''),
      nullif(new.raw_user_meta_data->>'full_name', ''),
      nullif(new.raw_user_meta_data->>'displayName', ''),
      nullif(new.raw_user_meta_data->>'display_name', ''),
      nullif(split_part(new.email, '@', 1), ''),
      'Sporcu'
    ),
    coalesce(new.raw_app_meta_data->>'provider', 'email')
  );
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
