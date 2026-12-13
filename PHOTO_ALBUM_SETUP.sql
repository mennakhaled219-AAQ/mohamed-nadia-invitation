-- Mohamed & Nadia private wedding photo album
-- Run this entire script in Supabase Dashboard > SQL Editor.
-- This creates a PRIVATE bucket. Guests can upload photos but cannot list, view,
-- download, or delete anyone's uploads. Only explicitly allowlisted admin users can manage them.

create extension if not exists pgcrypto;

create table if not exists public.wedding_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.wedding_photos (
  id uuid primary key default gen_random_uuid(),
  uploader_name text,
  original_filename text not null,
  object_path text not null unique,
  mime_type text not null,
  file_size bigint not null,
  created_at timestamptz not null default now(),
  constraint wedding_photo_name_length check (uploader_name is null or char_length(uploader_name) <= 60),
  constraint wedding_photo_filename_length check (char_length(original_filename) between 1 and 255),
  constraint wedding_photo_image_type check (mime_type in ('image/jpeg','image/png','image/webp','image/gif','image/heic','image/heif')),
  constraint wedding_photo_size check (file_size > 0 and file_size <= 15728640)
);

alter table public.wedding_admins enable row level security;
alter table public.wedding_photos enable row level security;

drop policy if exists "Admins can verify their own access" on public.wedding_admins;
create policy "Admins can verify their own access"
on public.wedding_admins for select to authenticated
using (user_id = auth.uid());

drop policy if exists "Guests can submit photo metadata" on public.wedding_photos;
create policy "Guests can submit photo metadata"
on public.wedding_photos for insert to anon, authenticated
with check (
  (uploader_name is null or char_length(uploader_name) <= 60)
  and char_length(original_filename) between 1 and 255
  and mime_type in ('image/jpeg','image/png','image/webp','image/gif','image/heic','image/heif')
  and file_size > 0 and file_size <= 15728640
  and object_path like '%-%'
);

drop policy if exists "Wedding admins can view all photo metadata" on public.wedding_photos;
create policy "Wedding admins can view all photo metadata"
on public.wedding_photos for select to authenticated
using (exists (select 1 from public.wedding_admins a where a.user_id = auth.uid()));

drop policy if exists "Wedding admins can delete photo metadata" on public.wedding_photos;
create policy "Wedding admins can delete photo metadata"
on public.wedding_photos for delete to authenticated
using (exists (select 1 from public.wedding_admins a where a.user_id = auth.uid()));

grant insert on public.wedding_photos to anon, authenticated;
grant select, delete on public.wedding_photos to authenticated;
grant select on public.wedding_admins to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('wedding-photos', 'wedding-photos', false, 15728640,
  array['image/jpeg','image/png','image/webp','image/gif','image/heic','image/heif'])
on conflict (id) do update set
  public = false,
  file_size_limit = 15728640,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Guests can upload wedding photos" on storage.objects;
create policy "Guests can upload wedding photos"
on storage.objects for insert to anon, authenticated
with check (bucket_id = 'wedding-photos');

drop policy if exists "Wedding admins can view wedding photos" on storage.objects;
create policy "Wedding admins can view wedding photos"
on storage.objects for select to authenticated
using (
  bucket_id = 'wedding-photos'
  and exists (select 1 from public.wedding_admins a where a.user_id = auth.uid())
);

drop policy if exists "Wedding admins can delete wedding photos" on storage.objects;
create policy "Wedding admins can delete wedding photos"
on storage.objects for delete to authenticated
using (
  bucket_id = 'wedding-photos'
  and exists (select 1 from public.wedding_admins a where a.user_id = auth.uid())
);

-- ADMIN ACCOUNTS (do this after running the script):
-- 1. In Supabase > Authentication > Users, create two users (you and Mohamed).
--    Keep public sign-ups disabled; create the accounts yourselves from the dashboard.
-- 2. Copy each user's UUID from the Users table.
-- 3. Replace the two UUID placeholders below and run this INSERT:
--
-- insert into public.wedding_admins (user_id)
-- values ('PASTE-MENNA-USER-UUID-HERE'), ('PASTE-MOHAMED-USER-UUID-HERE');
--
-- Do not add any other users to wedding_admins. Never put a service-role key in website code.
