# Vandana Tution Centre — EdTech Platform

React + Vite + Tailwind with Supabase Auth, PostgreSQL and Storage. No MongoDB, Express or separately hosted Node API.

## Included in this build

- Responsive navy / royal-gold public website, courses, about, contact, admission enquiry, WhatsApp and Google Maps.
- Supabase email/password signup, login, logout, email verification and password reset.
- Student and parent self-registration. Teacher/admin roles remain administrator-assigned.
- Role-aware student, parent and teacher workspaces; admin workspace.
- Admin course publishing, admission enquiry review, study-material uploads and live-class scheduling.
- Teacher assigned-batch view and class scheduling for assigned batches.
- Student upcoming classes, assignments, fee records, study library and timed MCQ tests.
- Parent linked-student attendance and fee overview (after admin-approved link).
- Server-side MCQ scoring RPC; answer-key columns are not granted to the browser.
- SQL extension for attendance, assignments/submissions, recorded lectures, progress, certificates, institute settings and RLS.
- Vercel SPA rewrite configuration.

## Important limitations — not production-enabled yet

Do not advertise these as working until separately configured and tested:

- Jitsi secure-room/JWT provisioning, recording and full classroom controls. A meeting URL alone is not secure enrolment-based access.
- Razorpay/Cashfree order creation and signed webhook verification. The portal can display manually verified payment links only.
- Automated email/WhatsApp notifications, SMS OTP, AI tutor and WhatsApp Business API.
- Video hosting / DRM and private signed video streaming.
- Full admin CRUD for every entity (teacher accounts, parent linking UI, batches/enrolments, recorded lectures, assignments, certificates, reports and settings).
- Full bilingual translations, parent-teacher booking, scholarship workflow and advanced AI analytics.
- The actual institute building photograph and separate logo were not available in this build workspace; replace the placeholder before launch.

This is an expanded working foundation, not a claim that every requested feature is complete or that production deployment has passed testing.

## 1. Local run

Requirements: Node.js 20+ and npm.

```bash
npm install
cp .env.example .env.local
npm run dev
```

Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in `.env.local` from Supabase Project Settings → API. Never use a service-role key in browser variables.

## 2. Supabase database

1. Create a project at https://supabase.com/dashboard.
2. Open SQL Editor and run `supabase/schema.sql`.
3. Then run `supabase/schema-extension.sql`.
4. In Authentication → URL Configuration, add local and production redirect URLs, including `/reset-password`.
5. Configure email SMTP for reliable verification and password reset.
6. Sign up with the owner's email, verify it, then promote the owner in SQL Editor:

```sql
update public.profiles
set role = 'admin'
where id = (select id from auth.users where email = 'OWNER_EMAIL_HERE');
```

7. Admin creates teacher accounts and assigns teacher role. Parent signup is allowed, but parent access to student data requires an approved `parent_student_links` row.

Example admin-only parent linking:

```sql
insert into public.parent_student_links(parent_id, student_id, approved)
values ('PARENT_PROFILE_UUID', 'STUDENT_PROFILE_UUID', true);
```

8. Create courses, batches and active enrollments before expecting private batch resources or classes to appear.

## 3. Deploy to Vercel

1. Push this project to GitHub.
2. Import the repository at https://vercel.com/new.
3. Framework preset: Vite. Build command: `npm run build`. Output directory: `dist`.
4. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` to Vercel Project → Settings → Environment Variables.
5. Deploy, then set the exact Vercel URL as Supabase Site URL and add it to Redirect URLs.
6. Test signup, verification, reset password, role routing, RLS access, admission insert, upload/download, class scheduling and test scoring with separate accounts.

## 4. Provider integrations still needed

### Jitsi
Use an institute-controlled Jitsi deployment or supported hosted provider. Restricted classes need authenticated room provisioning with JWT or equivalent server-side access control. Never put signing secrets in `VITE_` variables. A simple meeting URL can be forwarded and is not secure access control.

### Payments
For a manual first stage, an admin may enter an official hosted payment link and mark payments paid only after checking the gateway dashboard. For automated payments, implement a Supabase Edge Function to create orders and verify signed Razorpay/Cashfree webhooks with server-held secrets. Never trust a browser callback for payment status.

### Email / WhatsApp / AI
Use a supported provider and store credentials only in Supabase Edge Function secrets. Configure consent and opt-out handling for messaging.

## 5. Security notes

- Supabase Auth manages password hashing and sessions; do not build a parallel JWT/password system in the browser.
- RLS is required for every student/parent/teacher-owned record. Review policies against real batch and family relationships before loading student records.
- The extension limits answer-key column access and provides server-side MCQ scoring RPCs.
- Add CAPTCHA/rate limiting for public admission enquiries, audit logs, backups and restore tests before high-volume use.
- Do not store card/UPI credentials. Store gateway transaction references and verified payment status only.

## 6. Final production checklist

- [ ] Run `npm install` and `npm run build` successfully in a clean environment.
- [ ] Run both SQL files in Supabase and review all RLS policies.
- [ ] Promote owner admin; assign teacher accounts; approve parent-student links.
- [ ] Add real institute logo and building photograph.
- [ ] Configure SMTP and Auth redirect URLs.
- [ ] Configure secure Jitsi room provisioning.
- [ ] Configure payment gateway and signed webhook function.
- [ ] Configure notifications provider.
- [ ] Test all roles with separate accounts and attempt cross-student access.
- [ ] Test mobile layouts and browser console.
- [ ] Deploy to Vercel and verify the actual production URL.
