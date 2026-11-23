This is a Turborepo monorepo of Godot 4.7 mobile games (npm workspaces).

- `apps/<game>/`: one Godot 4 project per game. GDScript only (no C#), GL Compatibility renderer, portrait.
- `packages/godot-tools/`: the `godot-tools` CLI (`sync`, `check`, `test`, `open`, `export`) shared by every game.
- `packages/godot-kit/`: shared GDScript for every game, with no game rules in it:
  - ports and adapters: `RandomProvider`, `KeyValueStore`, `Clock`, plus `SecureRandom`, `FileStore`, `SystemClock` and their test doubles (`SeededRandom` for build tools);
  - `SafeRead`: typed, range-checked reads of saves and data files (treat both as untrusted);
  - `SceneRouter`;
  - drawing and motion: `Smooth`, `Motion`, confetti;
  - the `UiFeedback` port;
  - `TestSuite` / `TestRunner`.

  Godot can't load files outside a project, so `godot-tools` copies the package into `apps/<game>/addons/godot_kit/` (gitignored) before every command. A game opts in by depending on `godot-kit` in its `package.json`. Edit the package, never the copy. Anything that is useful to a second game and knows nothing about Ludo belongs here.

## Architecture (every game follows it)

`src/` is split into layers. A layer may only use the layers listed before it.

1. `domain/`: the game's rules as pure data and functions. No nodes, no scenes, no files, no randomness except through a port (`RandomProvider`). Engine functions never change a state; they return a new one.
2. `application/`: use cases built on the domain: a match session, AI strategies, player controllers. Talks to the outside world only through base classes (ports) such as `MoveStrategy` and `PlayerController`.
3. `infrastructure/`: concrete adapters for ports (secure random, storage, later network).
4. `presentation/`: screens, widgets, theme. Reads state and listens to signals; never changes game rules. Screens are built from two folders, never from one-off styling.
   - `kit/`, `widgets/`, `theme/`, `draw/`: the design kit.
     - What it holds: the Royal Ludo Champions design (Material 3 dark tokens in `Palette`, Sora headlines and Outfit text, Material Symbols icons via `Symbol`, gold 3D action buttons, `Royal` pieces, `Cards`, cards with glows, pill toggles, sheets).
     - Layout: `Kit.vbox` / `Kit.hbox` / `Kit.pad` and `ScreenKit.page_scroller`.
     - It knows nothing about `App` or the game's rules. Taps and reduced motion go through the `UiFeedback` port, data comes in as parameters, and taps go out as signals or callables.
     - Sizes are CSS px x 1.85 (`UiTheme.CSS_PX`).
   - `components/`: Ludo pieces that may read `App` and the domain (`AppHeader`, `NavBar`, `HubFrame`, `WalletPill`, `HallCards`, `StoreItems`, `Purchase`, the reward sheets).
   - When a screen grows a self-contained part (a card, a section), move it into one of these: a generic shape goes to `kit/`, a Ludo-specific one to `components/`. The screen keeps only layout and what a tap does.
5. `config/app.gd`: the composition root (autoload `App`). The only place that chooses concrete classes.

SOLID in practice:

- New behaviour goes in a new class behind an existing port (a new AI difficulty is a new `MoveStrategy`), not as a branch inside an existing class.
- Screens are registered by name in `App.SCREENS`; adding a screen never changes the router.
- `tests/test_architecture.gd` enforces these layer rules on the source; a shortcut fails `test`.
- Keep files small and single-purpose. Board geometry lives only in `LudoBoard` (rules) and `BoardLayout` / `RadialLayout` (drawing: the 4-seat cross and the 5-8 seat round table).

## Commands

```sh
npx turbo run check test           # from the root: every game
npm run test --workspace ludo      # one game
npm run android --workspace ludo   # debug APK on the USB-connected phone
```

`check` imports the project headlessly and loads every script (catches script errors, even in scripts nothing uses yet). `test` runs `tests/run_tests.gd` headlessly. Both need Godot on `PATH` or in the `GODOT` environment variable. Run both before declaring a task done.

Never commit `export_credentials.cfg` or keystores.

Commit the `.uid` files next to scripts and shaders; Godot uses them to find resources.

Keep the app small. `.import` files are committed and hold the size settings:

- 2D pictures import as lossy WebP;
- 3D textures are capped at 512 px;
- models import without LODs.

Anything the code doesn't load goes in the preset's `exclude_filter`. `apps/ludo/docs/play-store.md` is the release checklist.
