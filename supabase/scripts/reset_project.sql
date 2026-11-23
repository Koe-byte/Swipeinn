-- Full project reset for a fresh test run.
--
-- Run this in the Supabase SQL editor (Dashboard -> SQL -> New query).
-- Deleting auth users cascades to public.users, listings, listing_likes,
-- listing_passes, matches, and messages, and frees every email address so the
-- same address can sign up again.
--
-- Why this is separate from "clearing the database": the Table Editor only
-- shows the public schema. Deleting public.users leaves the row in auth.users,
-- and GoTrue keeps rejecting that email with "User already registered".
--
-- This script does not delete Storage files. Empty the `avatars` and
-- `listing-photos` buckets from Dashboard -> Storage, or run:
--   supabase storage rm --experimental --remote -r ss:///avatars/users
--   supabase storage rm --experimental --remote -r ss:///listing-photos/users

begin;

-- Every account, profile, listing, like, pass, match, and message.
delete from auth.users;

commit;

-- Verify the reset:
-- select 'auth.users' as table_name, count(*) from auth.users
-- union all select 'public.users', count(*) from public.users
-- union all select 'public.listings', count(*) from public.listings
-- union all select 'public.listing_likes', count(*) from public.listing_likes
-- union all select 'public.listing_passes', count(*) from public.listing_passes
-- union all select 'public.matches', count(*) from public.matches
-- union all select 'public.messages', count(*) from public.messages;
