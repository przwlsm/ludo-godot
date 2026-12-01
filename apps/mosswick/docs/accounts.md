# Accounts (optional, guest first)

Players start as guests: everything stays on the phone and nothing is sent.
From Settings → "Back up your village", or "Played before? Sign in" on the
title screen, they can:

- **create an account** with just a keeper name and an email: no password, no email to wait
  for. They are in at once and this phone's progress is backed up. (The account gets a long
  random password the player never sees.)
- **verify the email later**: Account → "Verify email" sends a **6-digit code**; typing it in
  marks the email verified (an "Email verified" badge replaces the button);
- **sign in** on another phone with a 6-digit code sent by email (no deep links needed). Using
  a code also verifies the email. Typing an email alone never signs in to an existing account;
- when both the phone and the account have progress, **choose which village to keep**;
- once signed in: pick a **panda avatar** and name, see the last backup, **back up now**, sign out.

Backups run by themselves after play (every screen change and when the app goes to the
background), only when the save changed. A backup is a snapshot of the save keys listed in
`App.BACKUP_KEYS`. Restored data is untrusted: only those keys, only dictionaries, size-capped, and
each service re-reads its key through `SafeRead` when the app reloads.

## Set up the Supabase project (once)

1. Create a free project at supabase.com for Mosswick (separate from Ludo's).
2. `npx supabase login` (in your own terminal), then from `apps/mosswick`:
   `npx supabase link --project-ref <ref>` and `npx supabase db push --remote` to run every file
   in `supabase/migrations` in order (accounts, invites, friends, email verify, security,
   league, usernames). Or paste them
   into the SQL Editor in that order.
3. Auth settings live in `supabase/config.jsonc`: **email confirmation off** (players verify
   later in the app), **6-digit codes** (`otp_length`), and the code email
   (`supabase/templates/magic_link.html`, which shows `{{ .Token }}`). Apply them with
   `npx supabase config diff`, then `npx supabase config push`.
4. **Authentication → URL Configuration**: nothing needed (no redirects are used).
5. Copy `supabase.example.cfg` to `supabase.cfg` and fill in the project URL and the
   **anon / publishable** key from Project Settings → API. Never the service_role key.
6. Deploy the deletion function: `npx supabase functions deploy delete-account --use-api`.
7. `npm run android --workspace mosswick` and try it.

## First launch: the welcome

A new player (not signed in, accounts set up in the build) meets the welcome after
"Tap to begin": pick a panda avatar, a **username** and an email, then play. Usernames are
unique ignoring case and are 3 to 20 letters, numbers or `_` (no spaces or look-alike
characters). The app asks `username_available` as the player types (it works before signing
in, and only says whether a name is in use), checks again before making the account, and the
unique index settles a race (the player picks another name; the account is kept). The email is
verified later from the profile. With no connection the player can start offline; the welcome
comes back next launch. Returning players use "Already have an account? Sign in".

## Verifying the email

Supabase marks every address confirmed when confirmation is off, so "verified" is kept in the
`email_checks` table instead. Only the function `confirm_email()` writes it, and only for a
login that began with a code emailed to the address (the JWT's `amr` says so). A login from
sign-up proves nothing, and the app can't fake it.

Someone could make an account with another person's address before they do. The first time the
real owner proves the address (Verify, or signing in with a code), the app gives the account a
new random password and ends every other login, so whoever made it is locked out.

## Invite friends and challenges

**Invites** (Friends screen, the Village banner, Settings → Friends, the out-of-lamps sheet):
every account gets a 6-character code (no 0/O or 1/I). A friend enters it within the first
two weeks of their account; once their backup reports 5 solved levels, **both** get 20 hint
lamps. An inviter is paid for at most 20 friends. A guest can enter a code first; it waits on
the phone and is used when they make an account.

- The server decides every reward. The `invite_rules` table holds the numbers
  (`inviter_lamps`, `friend_lamps`, `max_friends`, `solves_needed`, `join_days`): change them
  in the Table Editor at any time, no app update needed. The app shows whatever it returns.
- The tables are closed to the app; it can only call `my_invite()`, `redeem_invite(code)` and
  `collect_gifts()`. A gift is handed over once (marked collected in the same statement).
- Guards: one code per account ever, never your own or your invitee's, accounts older than
  `join_days` can't join, a lifetime counter for the cap (deleting friends doesn't reset it),
  at most `max_friends × 3` friends waiting, and one welcome gift per phone.
- An invite pays only once the friend has **verified their email**, so throwaway addresses
  earn nothing.
- What it can't stop: the "solved" count comes from the friend's own backup. Someone with many
  real email addresses could fake friends, but only up to the cap (400 lamps at the defaults).

**Challenges** need no server: after a solve, the share button sends the level and your time as
a code like `V43-161-K7P2QX` (Village level 43 in 2:41, plus your invite code). The friend enters
it on the Friends screen and plays the same puzzle against your time. A challenge pays no acorns
and records no progress, so any level can be raced. Letters: V Village, O Observatory Hill,
L Lantern Garden, D the daily (by day number).

Sharing opens Android's own share sheet (WhatsApp, Messages...) through Godot's built-in
AndroidRuntime bridge, no plugin. Elsewhere the text is copied to the clipboard.

The Play link carries `referrer=utm_source=invite&utm_content=<code>`. Reading it on install
(so the code fills itself in) needs the Play Install Referrer library, which is a later step.
For now the friend types or pastes the code.

## Friends and daily times

Players linked by an invite are friends automatically. A player who can't join any more (they
already used a code, or their account is older than two weeks) types a friend's code on the
Friends screen and is added as a friend instead, with no lamps. The Daily screen's
"Friends today" card lists you and your friends on today's daily, fastest first.

- The first solve of a day is the time that counts; the day must be today give or take one, so
  old days can't be filled in. A time that couldn't be sent waits on the phone and goes later.
- Friends see only your keeper name, avatar and daily times. At most 200 friends each.
- Times are reported by the phone, so a cheater could post a fast one. Only their friends see it.

## Before release

- Play Console **Data safety**: the app now collects email address and user IDs (account
  management) and app activity (game progress, for backup; invite codes and who invited whom,
  for invite rewards; friends and daily puzzle times, shown to friends), all optional and
  deletable.
- Google Play allows rewarding invites. Never tie a reward to ratings or reviews.
- **Account deletion** is in the app (Account → Delete account), through the Edge Function
  `supabase/functions/delete-account` (deploy it: `supabase functions deploy delete-account`).
  The web way is `site/delete-account.html` (code by email, then delete), with the privacy
  policy beside it in `site/privacy.html`. Publish the folder on GitHub Pages (`site/README.md`)
  and put both links in Play Console (Privacy policy; Data safety → Delete account URL).
- Keep `site/privacy.html` matching the Settings privacy text and the Data safety form.
