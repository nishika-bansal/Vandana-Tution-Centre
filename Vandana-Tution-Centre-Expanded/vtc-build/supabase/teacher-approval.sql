-- Teacher access request and admin approval workflow.
-- Run this once in Supabase SQL Editor after deploying the matching frontend.

create table if not exists public.teacher_access_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  email text not null,
  full_name text not null default '',
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

alter table public.teacher_access_requests enable row level security;

drop policy if exists "users submit own teacher request" on public.teacher_access_requests;
create policy "users submit own teacher request"
on public.teacher_access_requests for insert to authenticated
with check (user_id = auth.uid() and status = 'pending');

drop policy if exists "admin read teacher requests" on public.teacher_access_requests;
create policy "admin read teacher requests"
on public.teacher_access_requests for select to authenticated
using (public.current_role() = 'admin');

drop policy if exists "admin review teacher requests" on public.teacher_access_requests;
create policy "admin review teacher requests"
on public.teacher_access_requests for update to authenticated
using (public.current_role() = 'admin')
with check (public.current_role() = 'admin');

grant select, insert, update on public.teacher_access_requests to authenticated;
