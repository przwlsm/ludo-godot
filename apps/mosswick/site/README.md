# Mosswick site

Three static pages for Google Play and players:

| Page | Use it for |
|---|---|
| `index.html` | Home: links to the game, privacy policy and account deletion |
| `privacy.html` | Play Console → Privacy policy URL; the in-game Privacy button |
| `delete-account.html` | Play Console → Data safety → "Delete account URL" |

`delete-account.html` lets a player delete their account without the game: they get a 6-digit
code by email, enter it, and confirm. It calls Supabase Auth and the `delete-account` Edge Function
directly (`delete.js`), with the public project URL and publishable key in `config.js` (the same
ones the game ships; never the service_role key). It needs the custom SMTP sender and the code
email template (see `../docs/accounts.md`); until then, players use the email address on the page.

## Before publishing

Replace these placeholders in all three pages:

- `SUPPORT_EMAIL`: the address that answers deletion requests and privacy questions.
- `DEVELOPER_NAME`: your developer name exactly as shown on the Play listing.

Then read `privacy.html` once more: it describes the game as it is today (no ads, no analytics).
Update it when that changes, and keep it matching the Settings → Privacy text in the game and the
Play Data safety form.

## Publish on GitHub Pages

1. On GitHub, create a **public** repository, e.g. `mosswick-site`.
2. Upload the files in this folder (`index.html`, `privacy.html`, `delete-account.html`,
   `style.css`, `config.js`, `delete.js`) to the repository root.
3. Repository → **Settings → Pages** → Source: "Deploy from a branch", branch `main`, folder
   `/ (root)` → Save.
4. After a minute the site is at `https://<your-user>.github.io/mosswick-site/`:
   - privacy policy: `https://<your-user>.github.io/mosswick-site/privacy.html`
   - account deletion: `https://<your-user>.github.io/mosswick-site/delete-account.html`
5. Put those two links in Play Console (Privacy policy, and Data safety → Data deletion).

## When something changes

- New Supabase project: rewrite `config.js` (URL and publishable key from Project Settings → API).
- Changed what the game stores: update `privacy.html`, the "What is deleted" list in
  `delete-account.html`, and the Data safety form.
