# Releasing Ludo Rumble on Google Play

What the app already does for the store, what still blocks an upload, and
what to fill in on Play Console. Dates and rules checked on 2026-10-28.

## Already done in the project

- **Size:** unused files are left out of the export (`exclude_filter` in
  `export_presets.cfg`). Pictures import as lossy WebP, 3D ground textures
  at 512 px (normal maps at 256 px), and the music as mono 32 kHz QOA. The
  hero models keep only the two animations the game plays
  (`tools/keep_hero_animations.gd`). The game's own files went from about
  33 MB to 5.8 MB.
- **Icon:** an adaptive launcher icon with foreground, background and
  monochrome (themed icon) layers, a legacy 192 px icon, and the 512 px
  store icon in `assets/icon/`. Re-render them with
  `godot --path . --script res://tools/render_icon.gd`.
- **Splash:** an emerald background with the gold emblem.
- **Godot 4.7.2 and Play's technical rules:** the "Android Play" preset
  builds an Android App Bundle through Gradle with target SDK 36
  (Android 16) and min SDK 24. The 64-bit engine library is aligned for
  16 KB memory pages. `npm run export:android` writes `build/ludo.aab`.
  One phone downloads about 33 MB.
- **Basics:** only the `VIBRATE` permission. No network, no ads, no
  purchases. Progress stays on the phone. The Android back button works on
  every screen, and the layout respects the notch and safe areas.

## Blockers before the first upload

1. **Create the upload key.** Keep it and its password safe and out of git
   (`*.keystore` and `*.jks` are already ignored):

   ```sh
   "C:/Program Files/Android/Android Studio/jbr/bin/keytool" -genkeypair -v \
     -keystore %USERPROFILE%/keys/ludo-rumble-upload.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   ```

   Turn on **Play App Signing** when you create the app. Google then holds
   the app signing key, and a lost upload key can be reset.
2. **Build the signed bundle.** Set these environment variables, so no
   password goes in a file, then run `npm run export:android`:

   ```sh
   GODOT_ANDROID_KEYSTORE_RELEASE_PATH=%USERPROFILE%/keys/ludo-rumble-upload.jks
   GODOT_ANDROID_KEYSTORE_RELEASE_USER=upload
   GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<your password>
   ```

## Play Console

- **App name:** "Ludo Rumble", on the store, the launcher and the welcome
  screen. "Royal Road" is the name of the cup series inside the game.
- **Short description** (80 characters at most):
  "Classic Ludo with 3D tables, eight royal cups and thrones to collect."
- **Full description:**

  > Roll, race and rule. Ludo Rumble is classic Ludo made beautiful: play
  > the computer or friends on one phone, on hand-painted and 3D tables.
  >
  > - Classic, Quick, Team and Points rules, for 2 to 8 players
  > - Eight Royal Road cups, each with its own throne to win
  > - 3D dioramas, painted boards, dice and pawn styles to unlock
  > - Daily spin, missions and a Royal Pass, all free
  > - Plays fully offline. No ads, no tracking.

- **Graphics:** the 512 px icon is `assets/icon/play_store_512.png`. You
  still need a 1024×500 feature graphic and 4 to 8 phone screenshots.
  Add 7-inch and 10-inch tablet screenshots too, because large-screen
  quality counts towards featuring.
- **Ads:** none. **In-app purchases:** none.
- **Data safety:** no data is collected and no data is shared. Nothing
  leaves the phone, and progress is stored only on the device.
- **Content rating:** a board game with captures and no violence. The daily
  spin awards free in-game coins with no real money involved, so answer the
  "simulated gambling" question honestly. It may raise the rating.
- **Target audience:** choosing ages 13 and over keeps the app outside the
  Families policy. Including children brings extra rules.
- **Privacy policy:** a URL is required even with no data collected. Host
  the text below on GitHub Pages or Google Sites:

  > **Privacy policy for Ludo Rumble**
  > Ludo Rumble does not collect, store on any server, or share any personal
  > information. The game has no accounts, ads, analytics or network access.
  > Your progress, coins and settings are saved only on your device and are
  > deleted when you uninstall the app. Contact: it-hafaz-team@raasoft.com.

## About Editor's Choice

Editor's Choice can't be applied for or tested. Google Play's editors pick
apps by hand. What they reward:

- **Quality and stability:** stay under Play's bad-behaviour thresholds in
  Android vitals (user-perceived crash rate 1.09%, ANR rate 0.47%), with
  smooth frame rates on mid-range phones.
- **Design:** consistent, polished visuals, with no placeholder or fake
  content.
- **Honesty:** the Online play tile no longer claims live players, and the
  match screen says online tables open soon before it seats computer
  players. The Friends tab still lists sample friends with online statuses
  and a challenge from "Neha"; replace or label them before release.
  Showing bots as real people breaks Play's deceptive-behaviour policy.
- **Large screens and accessibility:** tablet layouts, readable text and
  colour-blind-friendly pawns.
- **Momentum:** good ratings (4.5 or higher), regular updates, and a
  growing, engaged player base. Play Games Services achievements and
  leaderboards are a strong plus for games.
