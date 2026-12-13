# Private wedding photo album setup

The invitation now includes a guest-only upload form, and `album.html` is the private couple dashboard.

## One-time Supabase setup (required before uploads work)

1. Open the Supabase project for the invitation: https://supabase.com/dashboard/project/jfuwagkanyremnudeuhi
2. Open **SQL Editor** and run the full contents of `PHOTO_ALBUM_SETUP.sql`.
3. In **Authentication → Users**, create two accounts: one for each of the couple. Keep public sign-ups disabled.
4. Copy both user UUIDs and run the final INSERT statement at the bottom of the SQL file, replacing its two placeholders.
5. After the SQL and admin allowlist are in place, guests can upload and the couple can sign in at `/album.html`.

## Guest upload rules

- Photos only (JPEG, PNG, WebP, GIF, HEIC/HEIF).
- Up to 10 photos per submission.
- 15 MB maximum per photo.
- Guest name is optional.
- Guests cannot browse or download uploaded photos.

## Couple dashboard

Open `/album.html`, sign in using one of the two accounts, and view, download individually, download all as a ZIP, refresh, or delete photos.

The album uses a private Supabase Storage bucket and row-level security. The website only contains the Supabase publishable key; never add a service-role key to client-side code.
