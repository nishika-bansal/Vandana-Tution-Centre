-- Owner-only website editor setup. Run AFTER schema.sql and schema-extension.sql.
-- This migration grants website-content management only to the verified owner email.
-- The browser uses the public anon key; never place a service-role key in Vercel VITE_ variables.

drop policy if exists "public read settings" on public.institute_settings;
drop policy if exists "admin manage settings" on public.institute_settings;
create policy "public read website settings" on public.institute_settings
 for select using (key='website_content');
create policy "owner insert website settings" on public.institute_settings
 for insert to authenticated
 with check (key='website_content' and lower(coalesce(auth.jwt()->>'email',''))='nishikanansal4556@gmail.com');
create policy "owner update website settings" on public.institute_settings
 for update to authenticated
 using (key='website_content' and lower(coalesce(auth.jwt()->>'email',''))='nishikanansal4556@gmail.com')
 with check (key='website_content' and lower(coalesce(auth.jwt()->>'email',''))='nishikanansal4556@gmail.com');

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('website-assets','website-assets',true,5242880,array['image/jpeg','image/png','image/webp','image/svg+xml'])
on conflict(id) do update set public=true,file_size_limit=5242880,allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists "owner read website assets" on storage.objects;
drop policy if exists "owner upload website assets" on storage.objects;
drop policy if exists "owner update website assets" on storage.objects;
drop policy if exists "owner delete website assets" on storage.objects;
create policy "public read website assets" on storage.objects for select to anon,authenticated
 using(bucket_id='website-assets');
create policy "owner upload website assets" on storage.objects for insert to authenticated
 with check(bucket_id='website-assets' and lower(coalesce(auth.jwt()->>'email',''))='nishikanansal4556@gmail.com');
create policy "owner update website assets" on storage.objects for update to authenticated
 using(bucket_id='website-assets' and lower(coalesce(auth.jwt()->>'email',''))='nishikanansal4556@gmail.com')
 with check(bucket_id='website-assets' and lower(coalesce(auth.jwt()->>'email',''))='nishikanansal4556@gmail.com');
create policy "owner delete website assets" on storage.objects for delete to authenticated
 using(bucket_id='website-assets' and lower(coalesce(auth.jwt()->>'email',''))='nishikanansal4556@gmail.com');

-- Promote only the owner's already-created Supabase account to admin.
update public.profiles p set role='admin'
from auth.users u
where p.id=u.id and lower(u.email)='nishikanansal4556@gmail.com';
