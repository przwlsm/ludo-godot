# Releasing Mosswick on Google Play

What is ready, what still blocks the first upload, and what to fill in on Play Console.
Checked on 2026-12-15 after a full audit (security, economy, runtime and release config).

## Ready in the project

- **Build:** the "Android Play" preset builds an App Bundle through Gradle: target SDK 36,
  min SDK 24, arm64 + armv7, Godot 4.7.2. `npm run export:android --workspace mosswick` writes
  `build/mosswick.aab`. Pictures import as lossy WebP, music as QOA; tests, tools, docs and
  unused art are left out by `exclude_filter`.
- **Release builds sell nothing and show no ads** until the Play Billing and AdMob plugins are
  added: `OfflineBilling` and the empty `RewardedAds` are picked when `OS.is_debug_build()` is
  false, every "watch a video" offer hides itself, and premium themes are only free in debug.
  Products whose reward isn't built yet (`"soon": true` in `data/store.json`) only show in debug
  builds; `test_every_product_on_sale_grants_something_real` keeps it that way.
- **Fair economy:** replays, the daily puzzle, the weekend bonus, daily lamps, weekly gifts and
  ad caps can't be farmed by moving the phone's clock (every "already paid" marker only moves
  forward). Saves and data files are validated on load.
- **Saves survive crashes:** each save file keeps its previous copy (`.bak`), and a damaged file
  falls back to it. An automatic cloud backup never replaces a bigger cloud save with a smaller
  one (only "Back up now" can).
- **Stability:** Back works on every screen (a test forbids screens from calling
  `router.back()`, which recursed forever on the Trophy Cabinet). Background work (hints, Zen
  puzzles) is always waited on, even when its screen closes; a hint never charges a lamp on a
  screen that is leaving. The frame rate is capped at 60.
- **Accounts:** optional, guest first. In-app deletion (Account → Delete account), a web
  deletion page (`site/delete-account.html`) and the `delete-account` Edge Function.
- **Accessibility, tablets, icon, splash, feature graphic:** see `editors-choice.md`.

## Blockers before the first upload (you)

1. **Point `GODOT` at 4.7.2.** The user environment variable still names Godot 4.3, which reads
   the 4.7 accessibility code as script errors. `godot-tools` now skips an older Godot and finds
   `%LOCALAPPDATA%\Programs\Godot\v4.7.2` on its own, but fix the variable anyway:
   `setx GODOT "%LOCALAPPDATA%\Programs\Godot\v4.7.2\Godot_v4.7.2-stable_win64_console.exe"`.
2. **Email sender (SMTP) for accounts.** Supabase's built-in mail only reaches team members,
   so sign-in codes never reach players. Set up a custom SMTP sender (Resend, SendGrid, …),
   then uncomment `smtp` and the `magic_link` template in `supabase/config.jsonc` and run
   `npx supabase config push`. Until then, either keep accounts out of the build
   (`environment="offline"` in `supabase.cfg`) or players can't sign in on a new phone.
3. **Push the new migration:** `npx supabase db push --remote` (adds
   `20261215000000_save_size.sql`, which measures the real size of a cloud save). Also confirm
   `20261128140000_league.sql` and `20261130000000_usernames.sql` are applied.
4. **Publish the site.** Replace `DEVELOPER_NAME` and `SUPPORT_EMAIL` in `site/*.html`, publish
   it (steps in `site/README.md`) and serve it with real `Content-Security-Policy` and
   `X-Frame-Options: DENY` headers if the host allows it (a `<meta>` CSP can't stop framing).
5. **Upload key.** Create it outside the repo and turn on Play App Signing:

   ```sh
   "C:/Program Files/Android/Android Studio/jbr/bin/keytool" -genkeypair -v \
     -keystore %USERPROFILE%/keys/mosswick-upload.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   ```

   Then build with the password in environment variables only:
   `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER=upload`,
   `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`, and run `npm run export:android`.
6. **Version.** Set `version/name` to `1.0.0` in both presets (and `config/version` in
   `project.godot`) for launch; raise `version/code` on every upload.
7. **Trademark check** of "Mosswick" by an attorney (see the project notes).

## Before turning on purchases or ads (not needed for a free 1.0)

The ports are ready, but these must be done with the plugins, not after:

- **Purchase tokens.** `Billing.purchased` carries only a product id. Add the purchase token,
  keep a set of processed tokens, grant consumable lamps only after `consume` succeeds,
  acknowledge non-consumables, and ideally verify tokens server-side (Edge Function + Play
  Developer API). Otherwise a replayed purchase can grant lamps twice.
- **Bought lamps vs. cloud restore.** A restore overwrites the wallet, so lamps bought on this
  phone before signing in are lost. Keep purchased lamps in a ledger keyed by token and merge
  it on restore.
- **Server-side wallet.** A player can write any number into their own cloud save through the
  API and restore it. Harmless while lamps are free; before selling lamps, add a `BEFORE UPDATE`
  trigger on `saves` that refuses implausible wallet jumps, or move the wallet to the server.
- **Build the "soon" products** (Remove Ads needs interstitials first; the Supporter Crate's
  decoration set and the decor packs need the decorations), then drop their `"soon"` flags.

## Known, accepted for 1.0

- Friends league times and the invite "5 solves" gate come from the player's own phone, so a
  determined cheater can fake them. The rewards are small and capped server-side.
- Adding a friend needs only their code (no request/accept), and the code is in shared
  challenge links; friends see only name, avatar and daily times.
- The earned "Village Keeper" title is written by the phone (cosmetic).
- Idle animations (motes, pieces, Barnaby) still redraw every frame; worth throttling to
  ~20 Hz after launch if Android vitals show battery or heat complaints.
- An open puzzle isn't saved if Android kills the app in the background.

## Play Console

- **App name:** "Mosswick: Puzzle Village". Package `com.gamestudio.mosswick`.
- **Short description** (≤ 80 characters):
  "Calm logic puzzles in a storybook village. Restore Mosswick, one puzzle at a time."
- **Full description** (draft):

  > Place the Mosscaps so every row, column and garden patch has its share, and no two touch,
  > not even diagonally. Every puzzle has one answer you can reach by logic alone.
  >
  > - Hundreds of hand-checked puzzles across the Village, Observatory Hill and Lantern Garden
  > - A daily puzzle, weekend shaped boards and an endless Zen Garden
  > - Barnaby the owl explains every hint, so you learn the tricks instead of guessing
  > - Restore the village's buildings with the acorns you earn
  > - No timers, no lives, no energy. Play at your own pace, offline
  > - Colour-blind patterns, screen reader support and reduced motion

- **Graphics:** icon `assets/icon/play_store_512.png`, feature graphic
  `docs/store/feature_graphic.png`, 4–8 phone screenshots plus 7" and 10" tablet ones
  (`tools/capture_screens.tscn` makes clean ones).
- **Ads:** none in 1.0 (answer "No"). **In-app purchases:** none in 1.0.
- **Data safety** (with accounts on; answer "no data collected" only if the build is offline):
  - Collected, optional: **Email address** (account management), **Name** (the keeper name,
    app functionality), **Other user-generated content / game progress** (cloud save,
    app functionality), **App interactions** (daily puzzle times shown to friends).
  - Not shared with third parties (Supabase is a processor). Encrypted in transit. Users can
    request deletion: in the app and at the `delete-account.html` URL.
- **Content rating:** IARC questionnaire; a puzzle game with no violence (expected Everyone).
  Users can interact (friends see names and times): answer the user-interaction questions yes.
- **Target audience:** choose **13 and over**. The art is cute, but accounts collect an email;
  including children brings the Families policy and COPPA rules.
- **Closed test:** a new personal developer account needs 12 testers for 14 days first.
- **Featuring:** send the nomination form 4+ weeks before launch (see `editors-choice.md`).
