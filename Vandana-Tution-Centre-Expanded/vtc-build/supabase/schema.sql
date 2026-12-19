-- Run in Supabase SQL Editor. This schema uses Supabase Auth (no custom password/JWT implementation).
create extension if not exists pgcrypto;
create type public.app_role as enum ('student','parent','teacher','admin');
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '', role public.app_role not null default 'student',
  phone text, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into public.profiles(id,full_name,role) values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''),case when new.raw_user_meta_data->>'requested_role'='parent' then 'parent'::public.app_role else 'student'::public.app_role end); return new; end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
create or replace function public.current_role() returns public.app_role language sql stable security definer set search_path=public as $$ select role from public.profiles where id=auth.uid() $$;
-- Prevent self-promotion through the profile update policy. SQL Editor (auth.uid() is null) can still bootstrap the first admin.
create or replace function public.prevent_role_escalation() returns trigger language plpgsql security definer set search_path=public as $$
begin if new.role is distinct from old.role and auth.uid() is not null and coalesce(public.current_role(),'student'::public.app_role) <> 'admin' then raise exception 'Only an administrator can change account roles'; end if; return new; end; $$;
create trigger profiles_role_guard before update on public.profiles for each row execute function public.prevent_role_escalation();
create table public.courses(id uuid primary key default gen_random_uuid(),title text not null,description text not null default '',subjects text[] not null default '{}',fee_inr integer,mode text not null default 'online_and_offline',is_published boolean not null default false,created_at timestamptz not null default now());
create table public.batches(id uuid primary key default gen_random_uuid(),course_id uuid references public.courses(id) on delete set null,name text not null,teacher_id uuid references public.profiles(id),schedule_text text not null default '',is_active boolean not null default true,created_at timestamptz not null default now());
create table public.enrollments(id uuid primary key default gen_random_uuid(),student_id uuid not null references public.profiles(id) on delete cascade,batch_id uuid not null references public.batches(id) on delete cascade,status text not null default 'pending',created_at timestamptz not null default now(),unique(student_id,batch_id));
create table public.admission_applications(id uuid primary key default gen_random_uuid(),application_no text not null unique default ('VTC-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,10))),student_name text not null,guardian_name text,mobile text not null,email text,current_class text,school_college text,course text not null,subjects text[] not null default '{}',address text,status text not null default 'pending' check(status in ('pending','reviewing','approved','rejected')),created_at timestamptz not null default now());
create table public.live_classes(id uuid primary key default gen_random_uuid(),title text not null,course_id uuid references public.courses(id) on delete set null,batch_id uuid references public.batches(id) on delete cascade,teacher_id uuid references public.profiles(id),starts_at timestamptz not null,ends_at timestamptz not null,meeting_url text,provider text not null default 'jitsi',description text not null default '',status text not null default 'scheduled' check(status in ('scheduled','cancelled','completed')),created_at timestamptz not null default now(),check(ends_at>starts_at));
create table public.study_materials(id uuid primary key default gen_random_uuid(),title text not null,subject text,course text,batch_id uuid references public.batches(id) on delete cascade,description text not null default '',file_path text not null,is_public boolean not null default false,is_published boolean not null default false,uploaded_by uuid references public.profiles(id),created_at timestamptz not null default now());
create table public.announcements(id uuid primary key default gen_random_uuid(),title text not null,body text not null,is_published boolean not null default false,created_at timestamptz not null default now());
create table public.tests(id uuid primary key default gen_random_uuid(),title text not null,description text,course_id uuid references public.courses(id),duration_minutes integer not null default 30,negative_marking numeric(5,2) not null default 0,is_published boolean not null default false,created_by uuid references public.profiles(id),created_at timestamptz not null default now());
create table public.test_questions(id uuid primary key default gen_random_uuid(),test_id uuid not null references public.tests(id) on delete cascade,question text not null,options jsonb not null,correct_index integer not null check(correct_index between 0 and 5),explanation text,marks numeric(6,2) not null default 1);
create table public.test_attempts(id uuid primary key default gen_random_uuid(),test_id uuid not null references public.tests(id) on delete cascade,student_id uuid not null references public.profiles(id) on delete cascade,answers jsonb not null default '{}',score numeric(8,2),submitted_at timestamptz,created_at timestamptz not null default now());
create table public.notifications(id uuid primary key default gen_random_uuid(),user_id uuid references public.profiles(id) on delete cascade,title text not null,body text not null,read_at timestamptz,created_at timestamptz not null default now());
create table public.parent_student_links(parent_id uuid not null references public.profiles(id) on delete cascade,student_id uuid not null references public.profiles(id) on delete cascade,approved boolean not null default false,primary key(parent_id,student_id));
create table public.payments(id uuid primary key default gen_random_uuid(),student_id uuid not null references public.profiles(id),amount_inr integer not null check(amount_inr>0),currency text not null default 'INR',provider text not null default 'manual_link',payment_url text,status text not null default 'pending' check(status in ('pending','paid','failed','refunded')),reference text,created_at timestamptz not null default now());

alter table public.profiles enable row level security;
alter table public.courses enable row level security;
alter table public.batches enable row level security;
alter table public.enrollments enable row level security;
alter table public.admission_applications enable row level security;
alter table public.live_classes enable row level security;
alter table public.study_materials enable row level security;
alter table public.announcements enable row level security;
alter table public.tests enable row level security;
alter table public.test_questions enable row level security;
alter table public.test_attempts enable row level security;
alter table public.notifications enable row level security;
alter table public.parent_student_links enable row level security;
alter table public.payments enable row level security;

create policy "profiles read self or admin" on public.profiles for select using(id=auth.uid() or public.current_role()='admin' or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l where l.parent_id=auth.uid() and l.student_id=profiles.id and l.approved)));
create policy "profiles update self or admin" on public.profiles for update using(id=auth.uid() or public.current_role()='admin') with check(id=auth.uid() or public.current_role()='admin');
create policy "read published courses or staff courses" on public.courses for select using(is_published or public.current_role() in ('admin','teacher'));
create policy "admin manage courses" on public.courses for all using(public.current_role()='admin') with check(public.current_role()='admin');
create policy "signed in read batches" on public.batches for select to authenticated using(public.current_role() in ('admin','teacher') or exists(select 1 from public.enrollments e where e.batch_id=batches.id and e.student_id=auth.uid()));
create policy "admin manage batches" on public.batches for all using(public.current_role()='admin') with check(public.current_role()='admin');
create policy "enrollment visibility" on public.enrollments for select using(student_id=auth.uid() or public.current_role()='admin' or (public.current_role()='teacher' and exists(select 1 from public.batches b where b.id=enrollments.batch_id and b.teacher_id=auth.uid())) or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l where l.parent_id=auth.uid() and l.student_id=enrollments.student_id and l.approved)));
create policy "admin manage enrollments" on public.enrollments for all using(public.current_role()='admin') with check(public.current_role()='admin');
create policy "public submit admission" on public.admission_applications for insert to anon,authenticated with check(true);
create policy "admin review admissions" on public.admission_applications for select to authenticated using(public.current_role()='admin');
create policy "admin update admissions" on public.admission_applications for update to authenticated using(public.current_role()='admin') with check(public.current_role()='admin');
create policy "class visibility" on public.live_classes for select to authenticated using(public.current_role() in ('admin','teacher') or exists(select 1 from public.enrollments e where e.batch_id=live_classes.batch_id and e.student_id=auth.uid() and e.status='active') or exists(select 1 from public.parent_student_links l join public.enrollments e on e.student_id=l.student_id where l.parent_id=auth.uid() and l.approved and e.batch_id=live_classes.batch_id and e.status='active'));
create policy "admin and teacher manage classes" on public.live_classes for all to authenticated using(public.current_role()='admin' or (public.current_role()='teacher' and teacher_id=auth.uid())) with check(public.current_role()='admin' or (public.current_role()='teacher' and teacher_id=auth.uid()));
create policy "read published materials" on public.study_materials for select using(is_published and (is_public or (auth.uid() is not null and exists(select 1 from public.enrollments e where e.batch_id=study_materials.batch_id and e.student_id=auth.uid() and e.status='active')) or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l join public.enrollments e on e.student_id=l.student_id where l.parent_id=auth.uid() and l.approved and e.batch_id=study_materials.batch_id and e.status='active')) or public.current_role() in ('admin','teacher')));
create policy "admin and teacher manage materials" on public.study_materials for all to authenticated using(public.current_role()='admin' or (public.current_role()='teacher' and uploaded_by=auth.uid())) with check(public.current_role()='admin' or (public.current_role()='teacher' and uploaded_by=auth.uid()));
create policy "read published announcements" on public.announcements for select using(is_published or public.current_role()='admin');
create policy "admin manage announcements" on public.announcements for all to authenticated using(public.current_role()='admin') with check(public.current_role()='admin');
create policy "read published tests" on public.tests for select to authenticated using(is_published or public.current_role() in ('admin','teacher'));
create policy "admin teacher manage tests" on public.tests for all to authenticated using(public.current_role() in ('admin','teacher')) with check(public.current_role() in ('admin','teacher'));
create policy "questions visible for published tests" on public.test_questions for select to authenticated using(exists(select 1 from public.tests t where t.id=test_questions.test_id and (t.is_published or public.current_role() in ('admin','teacher'))));
create policy "admin teacher manage questions" on public.test_questions for all to authenticated using(public.current_role() in ('admin','teacher')) with check(public.current_role() in ('admin','teacher'));
create policy "attempts read own or authorized" on public.test_attempts for select using(student_id=auth.uid() or public.current_role() in ('admin','teacher') or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l where l.parent_id=auth.uid() and l.student_id=test_attempts.student_id and l.approved)));
create policy "students create own attempts" on public.test_attempts for insert to authenticated with check(student_id=auth.uid());
create policy "students update own attempts" on public.test_attempts for update to authenticated using(student_id=auth.uid() and submitted_at is null) with check(student_id=auth.uid());
create policy "notifications own or admin" on public.notifications for select to authenticated using(user_id=auth.uid() or public.current_role()='admin');
create policy "notifications update own" on public.notifications for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "admin create notifications" on public.notifications for insert to authenticated with check(public.current_role()='admin');
create policy "parent links own or admin" on public.parent_student_links for select to authenticated using(parent_id=auth.uid() or public.current_role()='admin');
create policy "admin manage parent links" on public.parent_student_links for all to authenticated using(public.current_role()='admin') with check(public.current_role()='admin');
create policy "payments own or parent or admin" on public.payments for select to authenticated using(student_id=auth.uid() or public.current_role()='admin' or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l where l.parent_id=auth.uid() and l.student_id=payments.student_id and l.approved)));
create policy "admin manage payments" on public.payments for all to authenticated using(public.current_role()='admin') with check(public.current_role()='admin');

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('study-materials','study-materials',false,26214400,array['application/pdf','image/jpeg','image/png','application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/msword','application/vnd.openxmlformats-officedocument.presentationml.presentation']) on conflict(id) do nothing;
create policy "admin teacher upload study files" on storage.objects for insert to authenticated with check(bucket_id='study-materials' and public.current_role() in ('admin','teacher'));
create policy "authorized download study files" on storage.objects for select to anon,authenticated using(bucket_id='study-materials' and (public.current_role() in ('admin','teacher') or exists(select 1 from public.study_materials m where m.file_path=name and m.is_published and m.is_public) or (auth.uid() is not null and exists(select 1 from public.study_materials m where m.file_path=name and m.is_published))));
create policy "admin teacher delete own study files" on storage.objects for delete to authenticated using(bucket_id='study-materials' and (public.current_role()='admin' or (public.current_role()='teacher' and owner_id=auth.uid()::text)));

-- Promote the institute owner after signing up (replace the email with the owner's verified login email):
-- update public.profiles set role='admin' where id=(select id from auth.users where email='OWNER_EMAIL_HERE');
