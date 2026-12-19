# Owner-only website editing setup

The website editor is intended for the owner account:
`nishikanansal4556@gmail.com`.

## One-time Supabase setup

1. Create/sign up to the website using the exact owner email above (do not share the password).
2. Open Supabase Dashboard → SQL Editor → New query.
3. Run `supabase/schema.sql` and then `supabase/schema-extension.sql` if they have not already been applied.
4. Open `supabase/owner-website-editor.sql` in this repository, copy its full contents into the Supabase SQL Editor and run it.
5. Sign out of the website and sign in again with the owner account. The SQL promotes the matching existing account to the admin role.
6. Open /dashboard. The Website Editor appears inside the Admin Dashboard.

## What is protected

- The editor UI checks the authenticated user's email.
- Supabase Row Level Security restricts the website-content settings row to the owner email.
- The website-assets bucket allows public reading of uploaded images, but only the owner email can upload, update or delete files.
- Do not place a Supabase service-role key in browser environment variables. Keep only the project's public anon/publishable key in Vercel.

## Important

The editor currently saves institute profile fields, homepage text, logo and building photo. Course, faculty, gallery and other content-management screens are separate follow-up work and are not represented as complete by this editor.
