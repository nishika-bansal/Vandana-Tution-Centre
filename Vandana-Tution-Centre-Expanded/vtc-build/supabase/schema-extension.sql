-- VANDANA TUTION CENTRE — platform extension (run AFTER schema.sql)
create table if not exists public.class_attendance(id uuid primary key default gen_random_uuid(),class_id uuid not null references public.live_classes(id) on delete cascade,student_id uuid not null references public.profiles(id) on delete cascade,status text not null default 'present' check(status in ('present','absent','late')),marked_by uuid references public.profiles(id),marked_at timestamptz not null default now(),unique(class_id,student_id));
create table if not exists public.assignments(id uuid primary key default gen_random_uuid(),title text not null,description text not null default '',batch_id uuid references public.batches(id) on delete cascade,teacher_id uuid references public.profiles(id),due_at timestamptz,attachment_path text,is_published boolean not null default false,created_at timestamptz not null default now());
create table if not exists public.assignment_submissions(id uuid primary key default gen_random_uuid(),assignment_id uuid not null references public.assignments(id) on delete cascade,student_id uuid not null references public.profiles(id) on delete cascade,answer_text text not null default '',attachment_path text,score numeric(7,2),feedback text,submitted_at timestamptz not null default now(),unique(assignment_id,student_id));
create table if not exists public.recorded_lectures(id uuid primary key default gen_random_uuid(),title text not null,description text not null default '',course_id uuid references public.courses(id) on delete set null,batch_id uuid references public.batches(id) on delete cascade,teacher_id uuid references public.profiles(id),video_url text not null,duration_seconds integer,is_published boolean not null default false,created_at timestamptz not null default now());
create table if not exists public.lecture_progress(lecture_id uuid not null references public.recorded_lectures(id) on delete cascade,student_id uuid not null references public.profiles(id) on delete cascade,seconds_watched integer not null default 0,completed boolean not null default false,updated_at timestamptz not null default now(),primary key(lecture_id,student_id));
create table if not exists public.certificates(id uuid primary key default gen_random_uuid(),student_id uuid not null references public.profiles(id) on delete cascade,title text not null,certificate_code text not null unique,issued_at timestamptz not null default now(),file_path text);
create table if not exists public.institute_settings(key text primary key,value jsonb not null default '{}'::jsonb,updated_at timestamptz not null default now(),updated_by uuid references public.profiles(id));
create index if not exists idx_live_classes_batch_start on public.live_classes(batch_id,starts_at);
create index if not exists idx_attendance_student on public.class_attendance(student_id,marked_at desc);
create index if not exists idx_assignments_batch_due on public.assignments(batch_id,due_at);
create index if not exists idx_notifications_user_created on public.notifications(user_id,created_at desc);
alter table public.class_attendance enable row level security; alter table public.assignments enable row level security; alter table public.assignment_submissions enable row level security; alter table public.recorded_lectures enable row level security; alter table public.lecture_progress enable row level security; alter table public.certificates enable row level security; alter table public.institute_settings enable row level security;
create policy "attendance read authorized" on public.class_attendance for select to authenticated using(student_id=auth.uid() or public.current_role()='admin' or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l where l.parent_id=auth.uid() and l.student_id=class_attendance.student_id and l.approved)) or (public.current_role()='teacher' and exists(select 1 from public.live_classes c where c.id=class_attendance.class_id and c.teacher_id=auth.uid())));
create policy "staff manage attendance" on public.class_attendance for all to authenticated using(public.current_role()='admin' or (public.current_role()='teacher' and exists(select 1 from public.live_classes c where c.id=class_attendance.class_id and c.teacher_id=auth.uid()))) with check(public.current_role()='admin' or (public.current_role()='teacher' and exists(select 1 from public.live_classes c where c.id=class_attendance.class_id and c.teacher_id=auth.uid())));
create policy "assignment visibility" on public.assignments for select to authenticated using(public.current_role() in ('admin','teacher') or (is_published and exists(select 1 from public.enrollments e where e.batch_id=assignments.batch_id and e.student_id=auth.uid() and e.status='active')) or (is_published and exists(select 1 from public.parent_student_links l join public.enrollments e on e.student_id=l.student_id where l.parent_id=auth.uid() and l.approved and e.batch_id=assignments.batch_id and e.status='active')));
create policy "teacher admin manage assignments" on public.assignments for all to authenticated using(public.current_role()='admin' or (public.current_role()='teacher' and teacher_id=auth.uid())) with check(public.current_role()='admin' or (public.current_role()='teacher' and teacher_id=auth.uid()));
create policy "submission visibility" on public.assignment_submissions for select to authenticated using(student_id=auth.uid() or public.current_role()='admin' or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l where l.parent_id=auth.uid() and l.student_id=assignment_submissions.student_id and l.approved)) or (public.current_role()='teacher' and exists(select 1 from public.assignments a where a.id=assignment_submissions.assignment_id and a.teacher_id=auth.uid())));
create policy "student submit own assignment" on public.assignment_submissions for insert to authenticated with check(student_id=auth.uid() and exists(select 1 from public.assignments a join public.enrollments e on e.batch_id=a.batch_id where a.id=assignment_submissions.assignment_id and e.student_id=auth.uid() and e.status='active' and a.is_published));
create policy "student update own submission" on public.assignment_submissions for update to authenticated using(student_id=auth.uid()) with check(student_id=auth.uid());
create policy "lecture visibility" on public.recorded_lectures for select to authenticated using(public.current_role() in ('admin','teacher') or (is_published and exists(select 1 from public.enrollments e where e.batch_id=recorded_lectures.batch_id and e.student_id=auth.uid() and e.status='active')) or (is_published and exists(select 1 from public.parent_student_links l join public.enrollments e on e.student_id=l.student_id where l.parent_id=auth.uid() and l.approved and e.batch_id=recorded_lectures.batch_id and e.status='active')));
create policy "staff manage lectures" on public.recorded_lectures for all to authenticated using(public.current_role()='admin' or (public.current_role()='teacher' and teacher_id=auth.uid())) with check(public.current_role()='admin' or (public.current_role()='teacher' and teacher_id=auth.uid()));
create policy "student own lecture progress" on public.lecture_progress for all to authenticated using(student_id=auth.uid() or public.current_role()='admin') with check(student_id=auth.uid() or public.current_role()='admin');
create policy "certificate visibility" on public.certificates for select to authenticated using(student_id=auth.uid() or public.current_role()='admin' or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l where l.parent_id=auth.uid() and l.student_id=certificates.student_id and l.approved)));
create policy "admin manage certificates" on public.certificates for all to authenticated using(public.current_role()='admin') with check(public.current_role()='admin');
create policy "public read settings" on public.institute_settings for select using(true);
create policy "admin manage settings" on public.institute_settings for all to authenticated using(public.current_role()='admin') with check(public.current_role()='admin');
-- Prevent the browser from reading answer keys. Do not enable online test taking until a server-side grading RPC is added.
revoke select on public.test_questions from anon,authenticated;
grant select(id,test_id,question,options,marks) on public.test_questions to authenticated;

-- Tighten material visibility for existing projects and support batch-scoped notes.
alter table public.study_materials add column if not exists batch_id uuid references public.batches(id) on delete cascade;
drop policy if exists "read published materials" on public.study_materials;
create policy "read published materials" on public.study_materials for select using(
 is_published and (is_public or public.current_role() in ('admin','teacher')
 or (auth.uid() is not null and exists(select 1 from public.enrollments e where e.batch_id=study_materials.batch_id and e.student_id=auth.uid() and e.status='active'))
 or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l join public.enrollments e on e.student_id=l.student_id where l.parent_id=auth.uid() and l.approved and e.batch_id=study_materials.batch_id and e.status='active'))
  ));
drop policy if exists "authorized download study files" on storage.objects;
create policy "authorized download study files" on storage.objects for select to anon,authenticated using(
 bucket_id='study-materials' and (
  exists(select 1 from public.study_materials m where m.file_path=name and m.is_published and m.is_public)
  or (auth.uid() is not null and exists(select 1 from public.study_materials m where m.file_path=name and m.is_published and (public.current_role() in ('admin','teacher') or exists(select 1 from public.enrollments e where e.batch_id=m.batch_id and e.student_id=auth.uid() and e.status='active') or (public.current_role()='parent' and exists(select 1 from public.parent_student_links l join public.enrollments e on e.student_id=l.student_id where l.parent_id=auth.uid() and l.approved and e.batch_id=m.batch_id and e.status='active')))))
  ));
-- Public signup may request only student or parent. Teacher/admin roles remain admin-assigned.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,full_name,role)
 values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''),case when new.raw_user_meta_data->>'requested_role'='parent' then 'parent'::public.app_role else 'student'::public.app_role end);
 return new;
end; $$;

-- Secure timed MCQ attempt flow: answer keys remain server-side; students cannot write scores.
create or replace function public.start_mcq_test(p_test_id uuid) returns uuid
language plpgsql security definer set search_path=public as $$
declare v_id uuid;
begin
 if auth.uid() is null or public.current_role()<>'student' then raise exception 'Student login required'; end if;
 if not exists(select 1 from public.tests where id=p_test_id and is_published) then raise exception 'Test is not available'; end if;
 if exists(select 1 from public.test_attempts where test_id=p_test_id and student_id=auth.uid() and submitted_at is not null) then raise exception 'This test has already been submitted'; end if;
 if exists(select 1 from public.test_attempts where test_id=p_test_id and student_id=auth.uid() and submitted_at is null) then
  select id into v_id from public.test_attempts where test_id=p_test_id and student_id=auth.uid() and submitted_at is null order by created_at desc limit 1;
  return v_id;
 end if;
 insert into public.test_attempts(test_id,student_id,answers) values(p_test_id,auth.uid(),'{}'::jsonb) returning id into v_id;
 return v_id;
end; $$;
create or replace function public.submit_mcq_test(p_attempt_id uuid,p_answers jsonb) returns table(attempt_id uuid,score numeric,submitted_at timestamptz)
language plpgsql security definer set search_path=public as $$
declare v_attempt public.test_attempts%rowtype; v_test public.tests%rowtype; v_score numeric:=0; v_wrong integer:=0; v_total integer:=0;
begin
 if auth.uid() is null or public.current_role()<>'student' then raise exception 'Student login required'; end if;
 select * into v_attempt from public.test_attempts where id=p_attempt_id and student_id=auth.uid() for update;
 if not found or v_attempt.submitted_at is not null then raise exception 'Attempt unavailable or already submitted'; end if;
 select * into v_test from public.tests where id=v_attempt.test_id and is_published;
 if not found then raise exception 'Test is not available'; end if;
 if now()>v_attempt.created_at + make_interval(mins=>v_test.duration_minutes) then raise exception 'Test time has expired'; end if;
 select coalesce(sum(case when (p_answers->>q.id::text)::integer=q.correct_index then q.marks else 0 end),0),
        count(*) filter(where p_answers ? q.id::text and (p_answers->>q.id::text)::integer<>q.correct_index),count(*)
 into v_score,v_wrong,v_total from public.test_questions q where q.test_id=v_test.id;
 v_score:=v_score-(v_wrong*v_test.negative_marking);
 update public.test_attempts set answers=coalesce(p_answers,'{}'::jsonb),score=v_score,submitted_at=now() where id=p_attempt_id;
 return query select p_attempt_id,v_score,now();
end; $$;
revoke all on function public.start_mcq_test(uuid) from public;
revoke all on function public.submit_mcq_test(uuid,jsonb) from public;
grant execute on function public.start_mcq_test(uuid) to authenticated;
grant execute on function public.submit_mcq_test(uuid,jsonb) to authenticated;
revoke insert,update on public.test_attempts from authenticated;
revoke select on public.test_questions from anon,authenticated;
grant select(id,test_id,question,options,marks) on public.test_questions to authenticated;

-- Restrict assignment submission writes: students cannot self-award marks or feedback.
revoke insert,update on public.assignment_submissions from authenticated;
grant insert(assignment_id,student_id,answer_text,attachment_path) on public.assignment_submissions to authenticated;
grant update(answer_text,attachment_path) on public.assignment_submissions to authenticated;
create or replace function public.grade_assignment_submission(p_submission_id uuid,p_score numeric,p_feedback text default '') returns void
language plpgsql security definer set search_path=public as $$
begin
 if auth.uid() is null or not (public.current_role()='admin' or (public.current_role()='teacher' and exists(select 1 from public.assignment_submissions s join public.assignments a on a.id=s.assignment_id where s.id=p_submission_id and a.teacher_id=auth.uid()))) then
  raise exception 'Not authorized to grade this submission';
 end if;
 update public.assignment_submissions set score=p_score,feedback=coalesce(p_feedback,'') where id=p_submission_id;
 if not found then raise exception 'Submission not found'; end if;
end; $$;
revoke all on function public.grade_assignment_submission(uuid,numeric,text) from public;
grant execute on function public.grade_assignment_submission(uuid,numeric,text) to authenticated;
