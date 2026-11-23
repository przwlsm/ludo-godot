# Accounts (optional, guest first)

Players start as guests: everything stays on the phone and nothing is sent.
From Settings → "Back up your village", or "Played before? Sign in" on the
title screen, they can:

- **create an account** (keeper name, email, password); this phone's progress is backed up at once;
- **sign in** with a password, or with a **6-digit code** sent by email (no deep links needed,
  and it doubles as "forgot password");
- when both the phone and the account have progress, **choose which village to keep**;
- once signed in: pick a **panda avatar** and name, see the last backup, **back up now**, sign out.

Backups run by themselves after play (every screen change and when the app goes to the
background), only when the save changed. A backup is a snapshot of the save keys listed in
`App.BACKUP_KEYS`. Restored data is untrusted: only those keys, only dictionaries, size-capped, and
each service re-reads its key through `SafeRead` when the app reloads.

## Set up the Supabase project (once)

1. Create a free project at supabase.com for Mosswick (separate from Ludo's).
2. **SQL Editor** → run `supabase/migrations/20261123000000_accounts.sql`.
3. **Authentication → Providers → Email**: enabled. Choose whether to require email confirmation
   (if on, a new player confirms by email, then signs in).
4. **Authentication → Email Templates → Magic Link**: make the email show the code, e.g.
   `Your Mosswick sign-in code: {{ .Token }}`. The app signs in with that code.
5. **Authentication → URL Configuration**: nothing needed (no redirects are used).
6. Copy `supabase.example.cfg` to `supabase.cfg` and fill in the project URL and the
   **anon / publishable** key from Project Settings → API. Never the service_role key.
7. Deploy the deletion function: `supabase functions deploy delete-account` (Supabase CLI).
8. `npm run android --workspace mosswick` and try it.

## Before release

- Play Console **Data safety**: the app now collects email address and user IDs (account
  management) and app activity (game progress, for backup), all optional and deletable.
- **Account deletion** is in the app (Account → Delete account), through the Edge Function
  `supabase/functions/delete-account` (deploy it: `supabase functions deploy delete-account`).
  Google Play also wants a **web link** for deletion requests; put one in the store listing.
- Update the privacy policy to match the Settings privacy text.
