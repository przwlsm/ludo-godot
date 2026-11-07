# Ludo Rumble (Godot 4.7)

Offline Ludo for Android and iOS: play the computer (Easy or Smart) or pass one phone around, 2 to 8 players (five or more sit at a round table). Five modes: Classic, Quick 1 coin, Quick 2 coins, Kill & Go, Points. Optional 2 v 2 teams on four seats. Royal Road knockout cups, a weekly tournament with leagues, a Royal Pass, and table themes including a photo-real rainforest.

The rules are a direct port of the TypeScript engine in `C:\Ludo\apps\ludo\src\domain`, so both versions play identically. The Royal Pass follows the reference app's season pass (30 tiers, a free track and a paid track), adapted for offline play.

## Look

A mobile-game layout: profile and wallet on top, tabs at the bottom (Home, Pass, Locker, Settings), chunky white tiles and buttons on a royal-blue table. Colours follow the 60-30-10 rule (`src/presentation/theme/palette.gd`): 60% the blue table, 30% white cards and navy bars, 10% marigold gold for the one main action and rewards plus the four Ludo colours. Buttons come in ranks: primary gold (one per screen), success green, secondary navy, outline white. Typeface: Baloo 2.

## Competitions

- **Royal Road** (`src/domain/cups/`): eight halls from the free Village Cup to the Legends Cup. Each is a four-player knockout: your semi-final, then the final, each a 1 v 1 Quick 2 game; the other semi-final is decided at the same time. The champion takes the prize, gems and the hall's throne; the runner-up gets the entry back. Leaving a cup game counts as a loss.
- **Weekly tournament** (`src/domain/tournament/`): every match against the computer scores 3 for a win and 1 otherwise. A leaderboard of 30 (computer rivals whose points build over the week) pays by rank on Monday, and your points move you between five leagues, Bronze to Legend, with gems for each new league reached.

## Theme Store

The Store tab sells ten 3D table themes (`src/presentation/board3d/`). Each one is a full diorama around a 3D stone board with glossy pawns: Sky Kingdom and Royal Hall are free; Pirate Cove, Medieval Village, Desert Oasis, Winter Wonderland and Sakura Garden cost coins; Haunted Night, Candy Land, Space Station and Volcano Forge cost gems (`Cosmetics.ITEMS`, `Progression.buy`). Tapping a theme opens a live, turning 3D preview. Themes are data in `themes_3d.gd` (world type, sky, colours, seat landmarks, scenery, weather), so a new one is one entry plus its store image in `assets/store/`. Models are Kenney's CC0 kits in `assets/kits/`. 3D themes apply to 2 to 4 player games; bigger tables use the flat round board.

## What makes it feel real

- **3D dice**: a rounded cube with inset pips. Press and hold to shake it in your hand (it rattles), let go to throw. It tumbles, bounces three times with falling height, rocks and settles, with a contact shadow that shrinks as it rises. Shake the phone to throw it, too.
- **Coins**: glossy pawns that hop square by square in arcs, squash slightly on landing, and fan out when stacked. A capture knocks the victim into the air with a screen shake and sparks; a coin home bursts in its colour.
- **Sound and touch**: every bounce clacks and buzzes in proportion to its height, every hop ticks, captures thump. All sounds are synthesised on the phone at start-up (`src/presentation/feedback/sound_bank.gd`); there are no audio files.
- **Table**: you always sit bottom-left, the seat on turn glows, and the dice glides to whoever is playing. The computer picks up and shakes the dice before throwing.

## Server (Supabase)

The game talks to the Supabase backend in `C:\Ludo\apps\ludo\supabase` when `supabase.cfg` names one. The file is gitignored; copy `supabase.example.cfg` to create it.

- `[app] environment` picks the section: `testing` (the shared test project) or `sandbox` (a separate project for experiments).
- Without the file, with an empty URL, or with `environment="offline"`, the game plays offline with the phone's own wallet.
- Only the project URL and the anon key go in the file. Never the service_role key or the database password.

| Part | Where |
| --- | --- |
| Ports (`AuthGateway`, `WalletGateway`, `ServerReply`) | `src/application/ports/` |
| Supabase adapters (`SupabaseAuth`, `SupabaseWallet`, `WalletMapper`) | `src/infrastructure/supabase/` |
| Guest or member, and wallet sync | `AccountService` |

`npm run smoke` checks the live server: guest sign-in, and that guests have no server wallet. Set `SMOKE_EMAIL` and `SMOKE_PASSWORD` to also read a member's wallet. It never spends.

## Economy and progress

Every number follows [docs/game-spec.md](docs/game-spec.md), the same rules as the Supabase backend in `C:\Ludo\apps\ludo\supabase`. Each rule is a small class in `src/domain/progression/`:

| Rule | Class |
| --- | --- |
| Vs-computer rewards: +50 coins and 40 XP for a win, 15 XP for a loss, 10 XP for pass and play, 25 paid wins a day | `OfflineReward` |
| Level curve and level-up rewards | `Leveling` |
| 7-day daily gift | `DailyGift` |
| Comeback rescue | `Rescue` |
| 4 spins a day, the first free | `LuckySpin` |
| 3 missions a day, picked per player as the server does | `Missions` |
| Season pass: 30 tiers of 150 XP, Royal track 250 gems | `RoyalPass` |
| Gems to coins | `GemExchange` |
| Piggy Bank | `PiggyBank` |
| Rewarded-ad caps | `AdRewards` |
| Guest Vault | `GuestVault` |

`ProfileService` is the one door screens use; each of its actions mirrors a server function. Progress is saved on the phone in `user://save/` (JSON).

## Run

```sh
npm run open      # opens the project in the Godot editor; press F5 to play
npm run test      # headless rule and session tests
npm run check     # headless import; fails on script errors
npm run android   # debug APK, installed and launched on the USB-connected phone
```

`npm run android` needs the Android SDK and JDK from Android Studio, Godot's 4.7.2 export templates, and the Android paths set in Godot's Editor Settings (Export > Android). USB debugging must be on.

## Structure

```text
src/domain/          Rules only: board, coins, moves, variants, turn engine,
                     and progression (the spec economy, Royal Pass, cosmetics).
src/application/     GameSession, controllers, AI, ProfileService, Preferences,
                     MatchRecorder. Ports: KeyValueStore, Clock.
src/infrastructure/  Ludo-only adapters (LocalFriendDirectory). The shared ones
                     (SecureRandom, FileStore, SystemClock and their test doubles)
                     come from packages/godot-kit, copied into addons/godot_kit/.
src/presentation/    Screens, board, 3D dice, sound and vibration, shaders;
                     kit/ + widgets/ (the design kit: no App, no rules) and
                     components/ (Ludo pieces built on it).
src/config/app.gd    Composition root: the only file that picks concrete classes.
tests/               Headless tests, one suite per area, plus test_architecture.gd
                     (the layer rules) and the kit's own suites.
```

How a match flows: `GameSession` emits a signal (`turn_started`, `rolled`, `choice_needed`, `moved`, `turn_passed`, `game_over`). The game screen plays the animation, sound and vibration for it, then calls `session.advance()`. Timing lives in the screen; rules live in the domain.

## Where to make common changes

| Change                        | Edit                                                     |
| ----------------------------- | -------------------------------------------------------- |
| App colours, type, buttons    | `src/presentation/theme/palette.gd`, `ui_theme.gd` (keep 60-30-10) |
| A board or dice look          | `src/presentation/theme/board_themes.gd`, `dice_skins.gd` |
| A new cosmetic                | `src/domain/cosmetics/cosmetics.gd`, plus its look above |
| Royal Pass rewards or pacing  | `src/domain/progression/royal_pass.gd`                   |
| Match rewards, daily bonus    | `src/domain/progression/progression.gd`                  |
| Board drawing and coin motion | `src/presentation/board/board_view.gd`                   |
| Dice look or throw            | `src/presentation/dice/dice_view.gd`                     |
| Sounds and vibration          | `src/presentation/feedback/`                             |
| A new AI difficulty           | New `MoveStrategy` in `src/application/ai/`, wire in `app.gd` |
| A new screen                  | New script in `src/presentation/screens/`, register in `App.SCREENS` |
| A rule                        | `src/domain/`, plus a test in `tests/domain/`            |

## Build for release

1. Create an upload keystore (the command is in `docs/play-store.md`) and set the `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD` environment variables.
2. Run `npm run export:android`. It builds `build/ludo.aab` for Google Play through the "Android Play" preset (Gradle build, target SDK 36). The first run installs Godot's Gradle template in `android/` (git-ignored) and downloads Gradle, so it takes a few minutes.

iOS export needs a Mac with Xcode: **Project > Export > Add > iOS**, export the Xcode project, and build it in Xcode.

## Credits

Typeface: [Baloo 2](https://fonts.google.com/specimen/Baloo+2), SIL Open Font License (`assets/fonts/OFL.txt`).
3D models: [Kenney](https://kenney.nl) castle, nature, pirate, graveyard, holiday, food, space, fantasy town and tower defense kits, CC0 (`assets/kits/*/License.txt`).
