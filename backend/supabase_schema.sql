-- តារាងវិសោធនកម្មច្បាប់
create table if not exists public.law_amendments (
  id text primary key,
  title text not null,
  reference text not null,
  effective_date text not null,
  old_text text not null,
  new_text text not null,
  source_url text not null,
  status text not null default 'PENDING_REVIEW'
    check (status in ('PENDING_REVIEW', 'APPROVED')),
  updated_at timestamptz not null default now()
);

-- តារាងសំណួរករណីសិក្សា
create table if not exists public.legal_questions (
  id text primary key,
  category text not null,
  level text not null default 'អ្នកចាប់ផ្ដើម',
  tag text not null,
  question text not null,
  options jsonb not null check (jsonb_typeof(options) = 'array'),
  answer_index integer not null check (answer_index >= 0),
  explanation text not null,
  source_url text not null,
  status text not null default 'PENDING_REVIEW'
    check (status in ('PENDING_REVIEW', 'APPROVED')),
  updated_at timestamptz not null default now()
);

-- បើក Row Level Security (ឱ្យ App អានបានតែទិន្នន័យដែលបានអនុម័តរួច)
alter table public.law_amendments enable row level security;
alter table public.legal_questions enable row level security;

grant select on public.law_amendments, public.legal_questions to anon, authenticated;

drop policy if exists "Public read approved amendments" on public.law_amendments;
create policy "Public read approved amendments"
  on public.law_amendments for select
  using (status = 'APPROVED');

drop policy if exists "Public read approved questions" on public.legal_questions;
create policy "Public read approved questions"
  on public.legal_questions for select
  using (status = 'APPROVED');
